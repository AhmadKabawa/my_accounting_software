import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PricingRoutes {
  static const priceLists = RouteItem('/pricing/price-lists', 'pricing.price-lists');
  static const priceRules = RouteItem('/pricing/price-rules', 'pricing.price-rules');
  static const List<RouteItem> all = [priceLists, priceRules];
}
