import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PricingEndpoints {
  static const priceLists = AppEndpoint('/rest/v1/price_lists');
  static const listPricingRules = AppEndpoint(
    '/rest/v1/rpc/list_pricing_rules_sorted',
  );
  static const savePricingRule = AppEndpoint('/rest/v1/rpc/save_pricing_rule');
  static const getPricingRuleDetail = AppEndpoint(
    '/rest/v1/rpc/get_pricing_rule_detail',
  );
  static const setPricingRuleStatus = AppEndpoint(
    '/rest/v1/rpc/set_pricing_rule_status',
  );
  static const deletePricingRule = AppEndpoint(
    '/rest/v1/rpc/delete_pricing_rule',
  );
  static const addRuleTarget = AppEndpoint('/rest/v1/rpc/add_rule_target');
  static const removeRuleTarget = AppEndpoint(
    '/rest/v1/rpc/remove_rule_target',
  );
  static const variantPrices = AppEndpoint('/rest/v1/variant_prices');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const setDefaultPriceList = AppEndpoint(
    '/rest/v1/rpc/set_default_price_list',
  );
  static const productTypes = AppEndpoint('/rest/v1/product_types');
  static const categories = AppEndpoint('/rest/v1/categories');
  static const brands = AppEndpoint('/rest/v1/brands');
  static const tags = AppEndpoint('/rest/v1/tags');
  static const products = AppEndpoint('/rest/v1/products');
}
