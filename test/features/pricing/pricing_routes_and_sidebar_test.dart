import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/routing/route_registry.dart';
import 'package:accounting_software/app/shell/destinations.dart';

void main() {
  test('pricing routes are registered for direct navigation', () {
    final paths = buildRegisteredRouteRegistry()
        .map((route) => route.path)
        .toSet();

    expect(
      paths,
      containsAll([
        PricingRoutes.overview.path,
        PricingRoutes.priceLists.path,
        PricingRoutes.priceRules.path,
        PricingRoutes.priceAlerts.path,
        CostsRoutes.costs.path,
        CostsRoutes.history.path,
      ]),
    );
  });

  test('pricing sidebar exposes all screens on its own shell branch', () {
    final pricing = appDestinations.singleWhere(
      (destination) => destination.item.label == PricingKeys.title,
    );

    expect(pricing.branchIndex, 2);
    expect(pricing.item.children.map((child) => child.path), [
      '/pricing/price-lists',
      '/pricing/price-rules',
      '/pricing/costs',
      '/pricing/costs/history',
      '/pricing/alerts',
    ]);
  });
}
