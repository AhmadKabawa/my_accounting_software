import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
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

  test('the products section lists the pricing screens', () {
    final section = appDestinations.singleWhere(
      (destination) => destination.item.label == NavKeys.productsPricing,
    );

    expect(section.extraBranches, contains(2));
    expect(
      section.item.children
          .map((child) => child.path)
          .where((path) => path.startsWith('/pricing')),
      [
        '/pricing/price-lists',
        '/pricing/price-rules',
        '/pricing/costs',
        '/pricing/alerts',
      ],
    );
  });
}
