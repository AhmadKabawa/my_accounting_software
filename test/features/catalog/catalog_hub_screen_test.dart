import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/routing/brands_routes.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/routing/countries_routes.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/pages/catalog_hub_screen.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_matrix.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('hub groups catalog areas and fits a narrow RTL viewport', (
    tester,
  ) async {
    await pumpScreenMatrix(
      tester,
      width: 280,
      direction: TextDirection.rtl,
      dark: false,
      textScale: 1.5,
      home: const Scaffold(body: CatalogHubScreen()),
    );

    expect(find.text(CatalogHubKeys.groupProductDefinition.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.groupProperties.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.groupClassification.en), findsOneWidget);
    expect(find.byType(AppCard), findsNWidgets(19));
    expect(tester.takeException(), isNull);

    await pumpScreenMatrix(
      tester,
      width: 1200,
      direction: TextDirection.ltr,
      dark: true,
      home: const Scaffold(body: CatalogHubScreen()),
    );
    expect(find.byType(AppCard), findsNWidgets(19));
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog hub search filters areas by translated name', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(home: const Scaffold(body: CatalogHubScreen())),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Countries');
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppCard),
        matching: find.text(CountriesKeys.title.en),
      ),
      findsOneWidget,
    );
    expect(find.byType(AppCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'catalog hub searches descriptions and uses the categories icon',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(home: const Scaffold(body: CatalogHubScreen())),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) => widget is AppIcon && widget.icon == AppIcons.categories,
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextFormField), 'logos');
      await tester.pumpAndSettle();

      expect(find.text(BrandsKeys.title.en), findsOneWidget);
      expect(find.text(CategoriesKeys.title.en), findsNothing);
      expect(find.byType(AppCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('countries catalog area opens its configured route', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: CatalogHubScreen()),
        ),
        GoRoute(
          path: CountriesRoutes.countries.path,
          builder: (context, state) =>
              const Scaffold(body: Text('countries-destination')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router: router));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(CountriesKeys.title.en));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CountriesKeys.title.en));
    await tester.pumpAndSettle();

    expect(find.text('countries-destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog hub area opens its configured route', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: CatalogHubScreen()),
        ),
        GoRoute(
          path: BrandsRoutes.brands.path,
          builder: (context, state) =>
              const Scaffold(body: Text('brands-destination')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router: router));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(BrandsKeys.title.en).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(BrandsKeys.title.en).last);
    await tester.pumpAndSettle();

    expect(find.text('brands-destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('products catalog area opens its configured route', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: CatalogHubScreen()),
        ),
        GoRoute(
          path: ProductsRoutes.products.path,
          builder: (context, state) =>
              const Scaffold(body: Text('products-destination')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router: router));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(ProductsKeys.title.en));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProductsKeys.title.en));
    await tester.pumpAndSettle();

    expect(find.text('products-destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}
