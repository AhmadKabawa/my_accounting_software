import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/app.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
class ProductPricingRemoteDataSourceImpl implements ProductPricingRemoteDataSource {
  const ProductPricingRemoteDataSourceImpl(this._api);
  final IApiClient _api;
  @override
  Future<ApiResult<List<ProductVariantPricingModel>>> getProductPricing(int productId, int priceListId) =>
    _api.post(ProductPricingEndpoints.getProductPricing,
      data: {'p_product_id': productId, 'p_price_list_id': priceListId},
      fromJsonList: (rows) => rows.map((row) => ProductVariantPricingModel(Map<String,dynamic>.from(row as Map))).toList());
  @override
  Future<ApiResult<ProductPriceMutationModel>> setVariantsPrice(List<int> ids, int priceListId, String amount) =>
    _api.post(ProductPricingEndpoints.setVariantsPrice,
      data: {'p_variant_ids': ids, 'p_price_list_id': priceListId, 'p_amount': amount},
      fromJsonList: (rows) => ProductPriceMutationModel(Map<String,dynamic>.from(rows.first as Map)));
  @override
  Future<ApiResult<ProductPriceMutationModel>> clearVariantsPrice(List<int> ids, int priceListId) =>
    _api.post(ProductPricingEndpoints.clearVariantsPrice,
      data: {'p_variant_ids': ids, 'p_price_list_id': priceListId},
      fromJsonList: (rows) => ProductPriceMutationModel(Map<String,dynamic>.from(rows.first as Map)));
  @override
  Future<ApiResult<List<ProductCostPreviewModel>>> previewCostChange(List<int> ids, String newCost) =>
    _api.post(ProductPricingEndpoints.previewCostChange,
      data: {'p_variant_ids': ids, 'p_new_cost': newCost},
      fromJsonList: (rows) => rows.map((row) => ProductCostPreviewModel(Map<String,dynamic>.from(row as Map))).toList());
}