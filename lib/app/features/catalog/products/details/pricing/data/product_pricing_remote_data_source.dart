import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
abstract interface class ProductPricingRemoteDataSource {
  Future<ApiResult<List<ProductVariantPricingModel>>> getProductPricing(int productId, int priceListId);
  Future<ApiResult<ProductPriceMutationModel>> setVariantsPrice(List<int> ids, int priceListId, String amount);
  Future<ApiResult<ProductPriceMutationModel>> clearVariantsPrice(List<int> ids, int priceListId);
  Future<ApiResult<List<ProductCostPreviewModel>>> previewCostChange(List<int> ids, String newCost);
}