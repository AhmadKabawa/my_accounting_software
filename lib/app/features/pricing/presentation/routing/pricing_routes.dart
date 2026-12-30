import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';

export '../../price_lists/presentation/routing/assignment_actions.dart'
    show AssignmentButton;

/// Pricing route declarations only. The GoRoutes are built once, in
/// `pricing_go_routes.dart`, and mounted only on the pricing shell branch.
abstract final class PricingRoutes {
  static const overview = RouteItem('/pricing', 'pricing.overview');
  static const priceLists = RouteItem(
    '/pricing/price-lists',
    'pricing.price-lists',
  );
  static const priceRules = RouteItem(
    '/pricing/price-rules',
    'pricing.price-rules',
  );
  static const priceAlerts = RouteItem('/pricing/alerts', 'pricing.alerts');
  static const List<RouteItem> all = [
    overview,
    priceLists,
    priceRules,
    priceAlerts,
    ...CostsRoutes.all,
  ];
}

/// Arguments for opening a rule editor from a product page.
class PriceRuleRouteArgs {
  const PriceRuleRouteArgs.createForProduct({
    required int productId,
    this.priceListId,
  }) : productId = productId,
       ruleId = null;

  const PriceRuleRouteArgs.open({required int ruleId})
    : ruleId = ruleId,
      productId = null,
      priceListId = null;

  final int? productId;
  final int? ruleId;
  final int? priceListId;
}
