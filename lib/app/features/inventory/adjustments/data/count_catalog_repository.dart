import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';

import '../domain/count_catalog.dart';
import 'count_repository.dart';

extension CountCatalogRepository on CountRepository {
  Future<Either<Failure, List<CountVariant>>> searchVariants(
    int warehouse, String query, int? after, int? product, List<int>? favorites,
    Map<int, String> units, {bool activeOnly = true}
  ) async {
    final result = await api.post<List<CountVariant>>(
      const AppEndpoint('/rest/v1/rpc/search_inventory_picker_variants'),
      data: {
        'p_warehouse_id': warehouse, 'p_query': query.trim(),
        'p_after_id': after, 'p_product_id': product,
        'p_favorite_variant_ids': favorites, 'p_active_only': activeOnly,
        'p_limit': inventoryPickerLimit,
      },
      fromJsonList: (rows) => [
        for (final j in rows.cast<CountRow>())
          CountVariant(
            id: j['id'] as int, product: j['product_id'] as int,
            sku: j['sku'] as String, active: j['is_active'] as bool,
            name: [j['product_name'], j['variant_name']].whereType<String>().join(' / '),
            colorId: j['product_color_id'] as int?, color: j['color_name'] as String?,
            sizeId: j['size_id'] as int?, size: j['size_name'] as String?,
            unitId: j['unit_id'] as int?, unit: units[j['unit_id']],
          ),
      ],
    );
    return result.toEither();
  }

  Future<Either<Failure, List<CountRow>>> _selectedVariants(Set<int>? selected) async {
    const fields = 'id,product_id,sku,variant_name,is_active,product_color_id,size_id,unit_id';
    if (selected == null) return all('product_variants', {'select': fields, 'order': 'id.asc'});
    final rows = <CountRow>[];
    for (var start = 0; start < selected.length; start += inventoryPickerLimit) {
      final result = await all('product_variants', {
        'select': fields, 'order': 'id.asc',
        'id': 'in.(${selected.skip(start).take(inventoryPickerLimit).join(',')})',
      });
      final error = result.fold((e) => e, (_) => null);
      if (error != null) return Left(error);
      rows.addAll(result.getOrElse(() => []));
    }
    return Right(rows);
  }

  Future<Either<Failure, CountCatalog>> catalog({Set<int>? selected}) async {
    final results = await Future.wait([
      all('products', {'select': 'id,name', 'order': 'id.asc'}),
      _selectedVariants(selected),
      all('product_colors', {'select': 'id,name', 'order': 'id.asc'}),
      all('sizes', {'select': 'id,name', 'order': 'id.asc'}),
      all('units', {'select': 'id,name', 'order': 'id.asc'}),
      all('categories', {'select': 'id,name', 'order': 'id.asc'}),
      all('product_categories', {
        'select': 'product_id,category_id',
        'order': 'product_id.asc,category_id.asc',
      }),
    ]);
    for (final r in results) {
      final f = r.fold<Failure?>((f) => f, (_) => null);
      if (f != null) return Left(f);
    }
    Map<int, String> names(int i) => {
      for (final r in results[i].getOrElse(() => []))
        r['id'] as int: r['name'] as String,
    };
    final colors = names(2), sizes = names(3), units = names(4);
    final categories = <int, Set<int>>{};
    for (final j in results[6].getOrElse(() => [])) {
      (categories[j['category_id'] as int] ??= {}).add(j['product_id'] as int);
    }
    return Right(
      CountCatalog(
        {
          for (final j in results[1].getOrElse(() => []))
            j['id'] as int: CountVariant(
              id: j['id'] as int,
              product: j['product_id'] as int,
              sku: j['sku'] as String,
              name: j['variant_name'] as String? ?? '',
              active: j['is_active'] as bool,
              colorId: j['product_color_id'] as int?,
              sizeId: j['size_id'] as int?,
              unitId: j['unit_id'] as int?,
              color: colors[j['product_color_id']],
              size: sizes[j['size_id']],
              unit: units[j['unit_id']],
            ),
        },
        names(0),
        names(5),
        categories,
        search: (warehouse, query, after, product, favorites) =>
            searchVariants(warehouse, query, after, product, favorites, units),
      ),
    );
  }
}
