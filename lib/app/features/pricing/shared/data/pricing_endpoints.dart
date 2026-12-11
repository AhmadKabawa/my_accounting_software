import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PricingEndpoints {
  static const priceLists = AppEndpoint('/rest/v1/price_lists');
  static const priceRules = AppEndpoint('/rest/v1/price_rules');
  static const variantPrices = AppEndpoint('/rest/v1/variant_prices');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const setDefaultPriceList = AppEndpoint('/rest/v1/rpc/set_default_price_list');
  static const productTypes = AppEndpoint('/rest/v1/product_types');
  static const categories = AppEndpoint('/rest/v1/categories');
  static const brands = AppEndpoint('/rest/v1/brands');
  static const products = AppEndpoint('/rest/v1/products');
}
