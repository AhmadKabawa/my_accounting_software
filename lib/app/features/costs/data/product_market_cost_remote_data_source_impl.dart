import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_market_cost_model.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_market_cost_remote_data_source.dart';
import 'product_market_cost_endpoints.dart';

class ProductMarketCostRemoteDataSourceImpl
    implements ProductMarketCostRemoteDataSource {
  const ProductMarketCostRemoteDataSourceImpl(this._api);
  final IApiClient _api;
  @override
  Future<ApiResult<List<ProductMarketCostModel>>> getProductMarketCosts(
    int productId,
  ) => _api.post(
    ProductMarketCostEndpoints.getProductMarketCosts,
    data: {'p_product_id': productId},
    fromJsonList: (rows) => rows
        .map(
          (row) =>
              ProductMarketCostModel(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

  @override
  Future<ApiResult<List<ProductMarketCostModel>>> getVariantMarketCostHistory(
    int variantId,
  ) => _api.post(
    ProductMarketCostEndpoints.getVariantMarketCostHistory,
    data: {'p_variant_id': variantId},
    fromJsonList: (rows) => rows
        .map(
          (row) => ProductMarketCostModel({
            ...Map<String, dynamic>.from(row as Map),
            'variant_id': variantId,
          }),
        )
        .toList(),
  );

  @override
  Future<ApiResult<int>> setVariantsMarketCost(
    List<int> variantIds,
    String amount,
    int currencyId,
    String reason,
  ) => _api.post(
    ProductMarketCostEndpoints.setVariantsMarketCost,
    data: {
      'p_variant_ids': variantIds,
      'p_amount': amount,
      'p_currency': currencyId,
      'p_reason': reason,
    },
    fromJsonList: (rows) => int.parse(
      (Map<String, dynamic>.from(rows.first as Map)['inserted_count'] ?? 0)
          .toString(),
    ),
  );
}
