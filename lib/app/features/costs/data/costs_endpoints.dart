import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class CostsEndpoints {
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const variantCosts = AppEndpoint('/rest/v1/variant_costs');
  static const productVariants = AppEndpoint('/rest/v1/product_variants');
  static const products = AppEndpoint('/rest/v1/products');
  static const adjustments = AppEndpoint('/rest/v1/cost_adjustments');
  static const setVariantsCost = AppEndpoint('/rest/v1/rpc/set_variants_cost');
  static const setVariantCost = AppEndpoint('/rest/v1/rpc/set_variant_cost');
  static const setModelCost = AppEndpoint('/rest/v1/rpc/set_model_cost');
  static const previewCostChange = AppEndpoint(
    '/rest/v1/rpc/preview_cost_change',
  );
}
