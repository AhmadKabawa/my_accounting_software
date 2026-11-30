import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/presentation/config/catalog_hub_areas.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/routing/countries_routes.dart';
import 'package:accounting_software/app/shell/destinations.dart';

import '../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('catalog hub and sidebar expose the same feature routes', (
    tester,
  ) async {
    late Set<String> hubPaths;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) {
            hubPaths = {
              for (final group in buildCatalogHubGroups(context))
                for (final area in group.areas)
                  if (area.routePath != null) area.routePath!,
            };
            return const SizedBox();
          },
        ),
      ),
    );

    final sidebarPaths = appDestinations[1].item.children
        .map((child) => child.path)
        .toSet();
    expect(hubPaths, unorderedEquals(sidebarPaths));

    final catalogOwnedFeaturePaths = CatalogRoutes.all
        .where(
          (route) =>
              route.path != CatalogRoutes.hub.path &&
              route.path != CatalogRoutes.masterData.path,
        )
        .map((route) => route.path)
        .toSet();
    expect(catalogOwnedFeaturePaths, contains(CountriesRoutes.countries.path));
    expect(catalogOwnedFeaturePaths.difference(sidebarPaths), isEmpty);
    expect(catalogOwnedFeaturePaths.difference(hubPaths), isEmpty);
  });
}
