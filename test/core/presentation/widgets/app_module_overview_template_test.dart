import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('module overview groups entries and filters localized content', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppModuleOverviewTemplate(
            titleKey: CatalogHubKeys.title,
            searchLabelKey: CatalogHubKeys.search,
            searchHintKey: CatalogHubKeys.searchHint,
            noResultsKey: CatalogHubKeys.noSearchResults,
            sections: [
              AppModuleOverviewSection(
                titleKey: CatalogHubKeys.groupProductDefinition,
                entries: [
                  AppModuleOverviewEntry(
                    icon: AppIcons.brands,
                    titleKey: BrandsKeys.title,
                    descriptionKey: CatalogHubKeys.brandsDescription,
                    onOpen: () {},
                  ),
                  AppModuleOverviewEntry(
                    icon: AppIcons.products,
                    titleKey: CatalogHubKeys.title,
                    descriptionKey: CatalogHubKeys.productsDescription,
                    onOpen: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsNWidgets(2));
    await tester.enterText(
      find.byType(TextFormField),
      CatalogHubKeys.groupProductDefinition.en,
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppCard), findsNWidgets(2));
    await tester.enterText(find.byType(TextFormField), 'logos');
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsOneWidget);
    expect(find.text(BrandsKeys.title.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.title.en), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'no-such-area');
    await tester.pumpAndSettle();
    expect(find.byType(AppCard), findsNothing);
    expect(find.text(CatalogHubKeys.noSearchResults.en), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('module overview card invokes its configured destination', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppModuleOverviewTemplate(
            titleKey: CatalogHubKeys.title,
            searchLabelKey: CatalogHubKeys.search,
            searchHintKey: CatalogHubKeys.searchHint,
            noResultsKey: CatalogHubKeys.noSearchResults,
            sections: [
              AppModuleOverviewSection(
                titleKey: CatalogHubKeys.groupProductDefinition,
                entries: [
                  AppModuleOverviewEntry(
                    icon: AppIcons.brands,
                    titleKey: BrandsKeys.title,
                    descriptionKey: CatalogHubKeys.brandsDescription,
                    onOpen: () => opened = true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppCard));
    await tester.pumpAndSettle();

    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
