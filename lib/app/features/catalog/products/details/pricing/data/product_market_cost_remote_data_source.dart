import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_model.dart';

abstract interface class ProductMarketCostRemoteDataSource {
  Future<ApiResult<List<ProductMarketCostModel>>> getProductMarketCosts(
    int productId,
  );
  Future<ApiResult<List<ProductMarketCostModel>>> getVariantMarketCostHistory(
    int variantId,
  );
  Future<ApiResult<int>> setVariantsMarketCost(
    List<int> variantIds,
    String amount,
    int currencyId,
    String reason,
  );
}
