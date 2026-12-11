import 'package:accounting_software/app/core/network/api_end_points.dart';
abstract final class ProductPricingEndpoints {
  static const getProductPricing = AppEndpoint('/rest/v1/rpc/get_product_pricing');
  static const setVariantsPrice = AppEndpoint('/rest/v1/rpc/set_variants_price');
  static const clearVariantsPrice = AppEndpoint('/rest/v1/rpc/clear_variants_price');
  static const previewCostChange = AppEndpoint('/rest/v1/rpc/preview_cost_change');
}