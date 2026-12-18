import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductMarketCostEndpoints {
  static const getProductMarketCosts = AppEndpoint(
    '/rest/v1/rpc/get_product_market_costs',
  );
  static const getVariantMarketCostHistory = AppEndpoint(
    '/rest/v1/rpc/get_variant_market_cost_history',
  );
  static const setVariantsMarketCost = AppEndpoint(
    '/rest/v1/rpc/set_variants_market_cost',
  );
}
