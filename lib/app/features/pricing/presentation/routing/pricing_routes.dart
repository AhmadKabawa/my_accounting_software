import 'package:accounting_software/app/core/routing/route_item.dart';

/// Pricing route declarations only. The GoRoutes are built once, in
/// `pricing_go_routes.dart`, and mounted only on the pricing shell branch.
abstract final class PricingRoutes {
  static const priceLists = RouteItem('/pricing/price-lists', 'pricing.price-lists');
  static const priceRules = RouteItem('/pricing/price-rules', 'pricing.price-rules');
  static const priceAlerts = RouteItem('/pricing/alerts', 'pricing.alerts');
  static const List<RouteItem> all = [priceLists, priceRules, priceAlerts];
}
