import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';

import '../domain/count_catalog.dart';
import 'count_repository.dart';

extension CountCatalogRepository on CountRepository {
  Future<Either<Failure, CountCatalog>> catalog() async {
    final results = await Future.wait([
      all('products', {'select': 'id,name', 'order': 'id.asc'}),
      all('product_variants', {
        'select':
            'id,product_id,sku,variant_name,is_active,product_color_id,size_id,unit_id',
        'order': 'id.asc',
      }),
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
      ),
    );
  }
}
