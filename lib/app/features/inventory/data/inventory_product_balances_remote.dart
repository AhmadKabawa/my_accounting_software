part of 'inventory_repository.dart';

Future<ApiResult<PaginatedResult<StockRow>>> _fetchProductBalances(
  IApiClient api,
  InventoryQuery query,
  List<int> warehouses, {
  int? productId,
}) => api.post<PaginatedResult<StockRow>>(
  const AppEndpoint('/rest/v1/rpc/get_inventory_product_balances'),
  data: {
    'p_query': {
      'mode': productId == null ? 'products' : 'variants',
      'warehouse_ids': warehouses,
      'offset': (query.page - 1) * query.pageSize,
      'limit': query.pageSize,
      'search': query.search,
      'ascending': query.ascending,
      'sort': query.sort == StockSort.variantCount ? 'variant_count' : 'name',
      if ((productId ?? query.product) case final id?) 'product_id': id,
      if (query.variant case final variant?) 'variant_id': variant,
      if (query.damaged) 'damaged': true,
    },
  },
  fromJson: (json) {
    final rows = (json['rows'] as List<Object?>).cast<StockRow>();
    final count = json['count'] as int;
    return PaginatedResult(
      items: productId == null ? rows.map(_productBalanceRow).toList() : rows,
      totalCount: count,
      currentPage: query.page,
      totalPages: count == 0
          ? 1
          : (count + query.pageSize - 1) ~/ query.pageSize,
    );
  },
);

StockRow _productBalanceRow(StockRow row) {
  final quantities = (row['quantities'] as List<Object?>).cast<StockRow>();
  return {
    ...row,
    'product_balance': StockProductBalance(
      [
        for (final quantity in quantities)
          if ((quantity['unit_id'], quantity['unit_name']) case (
            final int id,
            final String name,
          ))
            (
              unit: (id: id, name: name),
              available: Decimal.parse(
                quantity['quantity_available'] as String,
              ),
              reserved: Decimal.parse(quantity['quantity_reserved'] as String),
            ),
      ],
      hasUnknownUnits: quantities.any(
        (quantity) =>
            quantity['unit_id'] == null || quantity['unit_name'] == null,
      ),
    ),
  };
}
