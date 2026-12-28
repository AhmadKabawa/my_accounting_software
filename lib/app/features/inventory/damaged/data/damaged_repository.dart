import 'dart:async';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import '../../domain/inventory_models.dart';
import '../domain/damaged_stock.dart';
import '../domain/damaged_stock_repository.dart';

typedef _Row = Map<String, dynamic>;

class DamagedRepository implements DamagedStockRepository {
  const DamagedRepository(this.api);
  final IApiClient api;
  static const _stock = AppEndpoint('/rest/v1/v_stock_available');

  List<AccessWarehouse> warehouses(InventoryScope scope, DamagedQuery query) =>
      scope.warehouses
          .where(
            (w) =>
                w.type == 'DAMAGED' &&
                (query.branch == null || query.branch == w.branchId) &&
                (query.warehouse == null || query.warehouse == w.id),
          )
          .toList();

  Map<String, dynamic> parameters(
    Iterable<AccessWarehouse> scope,
    DamagedQuery q, {
    bool count = false,
  }) {
    final text = PostgrestValue.escapeLike(q.search.trim());
    final sort = q.sort == DamagedSort.product
        ? 'product_name'
        : 'quantity_available';
    return {
      'select': count
          ? 'variant_id'
          : 'variant_id,warehouse_id,branch_id,product_name,sku,'
                'variant_name,warehouse_name,quantity:quantity_available::text',
      'warehouse_id': _ids(scope.map((w) => w.id)),
      'quantity_available': 'gt.0',
      if (text.isNotEmpty)
        'or':
            '(product_name.ilike."*$text*",sku.ilike."*$text*",variant_name.ilike."*$text*")',
      'order':
          '$sort.${q.ascending ? 'asc' : 'desc'},warehouse_id.asc,variant_id.asc',
    };
  }

  @override
  Future<PaginatedResult<DamagedStock>> list(
    DamagedQuery query,
    InventoryScope scope, {
    Future<void>? cancelled,
  }) async {
    final token = cancelled == null ? null : CancelToken();
    if (cancelled != null) unawaited(cancelled.then((_) => token!.cancel()));
    if (!scope.canRead) throw const PermissionFailure();
    final permitted = warehouses(scope, query);
    if (permitted.isEmpty)
      return PaginatedResult(
        items: const [],
        totalCount: 0,
        currentPage: query.page,
        totalPages: 1,
      );
    final rows = _unwrap(
      await api.getPaginated<_Row>(
        _stock,
        fromJson: (r) => r,
        queryParameters: parameters(permitted, query),
        parser: PaginatedParserPresets.supabase,
        page: query.page,
        limit: query.pageSize,
        cancelToken: token,
      ),
    );
    final variants = await _labels(rows.items, token);
    return PaginatedResult(
      items: [
        for (final r in rows.items)
          DamagedStock(
            variant: r['variant_id'] as int,
            warehouse: r['warehouse_id'] as int,
            branch: r['branch_id'] as int?,
            product: r['product_name'] as String?,
            sku: r['sku'] as String?,
            variantName: r['variant_name'] as String?,
            warehouseName: r['warehouse_name'] as String?,
            available: Decimal.parse(r['quantity'] as String),
            color: variants[r['variant_id']]?.$1,
            size: variants[r['variant_id']]?.$2,
          ),
      ],
      totalCount: rows.totalCount,
      currentPage: rows.currentPage,
      totalPages: rows.totalPages,
      totalIsExact: rows.totalIsExact,
    );
  }

  @override
  Future<int?> count(DamagedQuery query, InventoryScope scope) async {
    if (!scope.canRead) throw const PermissionFailure();
    final permitted = warehouses(scope, query);
    if (permitted.isEmpty) return 0;
    final result = _unwrap(
      await api.getPaginated<int>(
        _stock,
        fromJson: (r) => r['variant_id'] as int,
        queryParameters: parameters(permitted, query, count: true),
        parser: PaginatedParserPresets.supabase,
        page: 1,
        limit: 1,
      ),
    );
    return result.totalIsExact ? result.totalCount : null;
  }

  Future<Map<int, (String?, String?)>> _labels(
    List<_Row> rows,
    CancelToken? token,
  ) async {
    if (rows.isEmpty) return const {};
    final variants = await _get(
      'product_variants',
      'id,product_color_id,size_id',
      rows.map((r) => r['variant_id'] as int).toSet(),
      token,
    );
    final results = await Future.wait([
      _get(
        'product_colors',
        'id,name',
        variants.map((r) => r['product_color_id']).whereType<int>().toSet(),
        token,
      ),
      _get(
        'sizes',
        'id,name',
        variants.map((r) => r['size_id']).whereType<int>().toSet(),
        token,
      ),
    ]);
    final colors = {
      for (final row in results.first) row['id']: row['name'] as String?,
    };
    final sizes = {
      for (final row in results.last) row['id']: row['name'] as String?,
    };
    return {
      for (final variant in variants)
        variant['id'] as int: (
          colors[variant['product_color_id']],
          sizes[variant['size_id']],
        ),
    };
  }

  Future<List<_Row>> _get(
    String table,
    String fields,
    Set<int> ids,
    CancelToken? token,
  ) async {
    if (ids.isEmpty) return const [];
    return _unwrap(
      await api.get<List<_Row>>(
        AppEndpoint('/rest/v1/$table'),
        cancelToken: token,
        queryParameters: {'select': fields, 'id': _ids(ids)},
        fromJsonList: (rows) => rows.cast<_Row>(),
      ),
    );
  }

  static String _ids(Iterable<int> ids) => 'in.(${ids.join(',')})';
  static T _unwrap<T>(ApiResult<T> result) => result.when(
    success: (data) => data,
    failure: (error) => throw ExceptionMapper.map(error),
  );
}
