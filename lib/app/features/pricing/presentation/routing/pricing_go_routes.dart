import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/pricing/presentation/pricing_overview_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_lists_screen.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rules_screen.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';

List<RouteBase> buildPricingGoRoutes() => [
  GoRoute(
    path: PricingRoutes.overview.path,
    name: PricingRoutes.overview.name,
    builder: (_, _) => const PricingOverviewScreen(),
  ),
  GoRoute(
    path: PricingRoutes.priceLists.path,
    name: PricingRoutes.priceLists.name,
    builder: (context, state) => const PriceListsScreen(),
  ),
  GoRoute(
    path: PricingRoutes.priceRules.path,
    name: PricingRoutes.priceRules.name,
    builder: (context, state) => PriceRulesScreen(
      editor: switch (state.extra) {
        final PriceRuleRouteArgs args => args,
        _ => null,
      },
    ),
  ),
  ...buildCostsGoRoutes(),
  GoRoute(
    path: PricingRoutes.priceAlerts.path,
    name: PricingRoutes.priceAlerts.name,
    builder: (context, state) => const PriceAlertsScreen(),
  ),
];
