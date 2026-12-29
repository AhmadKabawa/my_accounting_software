import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_measure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/cost_entry.dart';
import '../domain/costs_query.dart';
import '../domain/product_cost_list_repository.dart';
import 'costs_endpoints.dart';

class ProductCostListRemote implements ProductCostListRepository {
  const ProductCostListRemote(this._api);

  static const _page = AppEndpoint('/rest/v1/rpc/get_product_cost_page_sorted');
  static const maxPageSize = 50;
  static const _variantLimit = 500;
  final IApiClient _api;

  @override
  Future<Either<Failure, PaginatedResult<ProductCostRow>>> page(
    CostsQuery query,
  ) async {
    final sort = switch (query.sort) {
      'updated_at' => 'updatedAt',
      'product_name' => 'productName',
      _ => null,
    };
    if (sort == null) return const Left(ValidationFailure());
    final size = query.pageSize.clamp(1, maxPageSize);
    final result = await _api.post<PaginatedResult<ProductCostRow>>(
      _page,
      requiresAuth: true,
      data: {
        'p_search': query.search.trim(),
        'p_currency': query.currencyId,
        'p_offset': (query.page - 1) * size,
        'p_limit': size,
        'p_ascending': query.ascending,
        'p_sort': sort,
      },
      fromJson: (json) {
        final total = json['total_count'] as int;
        return PaginatedResult(
          items: List.unmodifiable([
            for (final row
                in (json['items'] as List).cast<Map<String, dynamic>>())
              ProductCostRow(
                id: row['product_id'] as int,
                name: row['product_name'] as String,
                updatedAt: DateTime.tryParse(
                  row['updated_at']?.toString() ?? '',
                ),
                measures: List.unmodifiable(
                  (row['rollups'] as List).cast<Map<String, dynamic>>().map(
                    _measure,
                  ),
                ),
              ),
          ]),
          totalCount: total,
          currentPage: query.page,
          totalPages: (total + size - 1) ~/ size,
        );
      },
    );
    return result.toEither();
  }

  static ProductCostMeasure _measure(Map<String, dynamic> row) {
    Decimal? decimal(String key) =>
        row[key] == null ? null : Decimal.parse(row[key].toString());
    return (
      kind: switch (row['measure']) {
        'average_cost' => ProductCostMeasureKind.average,
        'last_purchase_cost' => ProductCostMeasureKind.lastPurchase,
        _ => throw const FormatException('Unknown product cost measure'),
      },
      currencyId: row['currency_id'] as int?,
      currencyCode: row['currency_code'] as String?,
      minimum: decimal('minimum'),
      maximum: decimal('maximum'),
      distinctCount: row['distinct_count'] as int,
      missingCount: row['missing_count'] as int,
      variantCount: row['variant_count'] as int,
      variantIds: Set.unmodifiable((row['variant_ids'] as List).cast<int>()),
    );
  }

  @override
  Future<Either<Failure, ProductCostVariants>> variants(
    int productId, {
    required int? currencyId,
  }) async {
    final result = await _api.get<ProductCostVariants>(
      CostsEndpoints.variantCosts,
      requiresAuth: true,
      queryParameters: {
        'select':
            'variant_id,currency_id,average_cost,last_purchase_cost,updated_at,'
            'currencies(code,decimal_places,rounding_increment,rounding_method),'
            'product_variants!inner(sku,variant_name,products(id,name))',
        'product_variants.product_id': 'eq.$productId',
        'product_variants.is_active': 'eq.true',
        if (currencyId != null) 'currency_id': 'eq.$currencyId',
        'order': 'variant_id.asc',
        'limit': '${_variantLimit + 1}',
      },
      fromJsonList: (rows) => (
        rows: List.unmodifiable(
          rows
              .take(_variantLimit)
              .cast<Map<String, dynamic>>()
              .map(CostEntry.fromJson),
        ),
        truncated: rows.length > _variantLimit,
      ),
    );
    return result.toEither();
  }
}
