import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductPricingEndpoints {
  static const getProductPricing = AppEndpoint(
    '/rest/v1/rpc/get_product_pricing',
  );
  static const getProductPricingDetail = AppEndpoint(
    '/rest/v1/rpc/get_product_pricing_detail',
  );
  static const getProductRulePricing = AppEndpoint(
    '/rest/v1/rpc/get_product_rule_pricing',
  );
  static const getProductApplicableRules = AppEndpoint(
    '/rest/v1/rpc/get_product_applicable_rules',
  );
  static const getProductPriceAlerts = AppEndpoint(
    '/rest/v1/rpc/get_price_alerts_for_product',
  );
  static const getProductRuleAssignments = AppEndpoint(
    '/rest/v1/rpc/get_product_rule_assignments',
  );
  static const setVariantsPrice = AppEndpoint(
    '/rest/v1/rpc/set_variants_price',
  );
  static const clearVariantsPrice = AppEndpoint(
    '/rest/v1/rpc/clear_variants_price',
  );
  static const previewCostChange = AppEndpoint(
    '/rest/v1/rpc/preview_cost_change',
  );
  static const setModelCost = AppEndpoint('/rest/v1/rpc/set_model_cost');
  static const setVariantCost = AppEndpoint('/rest/v1/rpc/set_variant_cost');
  static const products = AppEndpoint('/rest/v1/products');
  static const priceLists = AppEndpoint('/rest/v1/price_lists');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const exchangeRates = AppEndpoint('/rest/v1/exchange_rates');
}
