import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_lists_screen.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rules_screen.dart';

abstract final class PricingRoutes {
  static const priceLists = RouteItem('/pricing/price-lists', 'pricing.price-lists');
  static const priceRules = RouteItem('/pricing/price-rules', 'pricing.price-rules');
  static const List<RouteItem> all = [priceLists, priceRules];
}

List<RouteBase> buildPricingGoRoutes() => [
  GoRoute(path: PricingRoutes.priceLists.path, name: PricingRoutes.priceLists.name,
    builder: (context, state) => const PriceListsScreen()),
  GoRoute(path: PricingRoutes.priceRules.path, name: PricingRoutes.priceRules.name,
    builder: (context, state) => const PriceRulesScreen()),
];
