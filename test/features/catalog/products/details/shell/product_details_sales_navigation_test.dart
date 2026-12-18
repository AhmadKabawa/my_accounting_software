import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_body.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'sales navigation opens barcodes and reflects selection ($locale)',
      (tester) async {
        useTranslations(locale);
        ProductDetailsLocation? selected;

        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            home: Scaffold(
              body: ProductDetailsPageBody.buildSalesUnitsTabs(
                selected: const ProductDetailsLocation(
                  tab: ProductDetailsTab.variants,
                ),
                onNavigate: (location) => selected = location,
                toolbar: const SizedBox.shrink(),
                summaryContent: const Text('summary tab content'),
                variantsContent: const Text('variants tab content'),
                priceContent: const Text('price tab content'),
                barcodeContent: const Text('barcode tab content'),
                printContent: const Text('print tab content'),
                quantityContent: const Text('quantity tab content'),
              ),
            ),
          ),
        );

        expect(find.byType(Tab), findsNWidgets(SalesUnitsTab.values.length));
        expect(find.text('variants tab content'), findsOneWidget);
        Future<void> tapTab(int index) async {
          final tab = find.byType(Tab).at(index);
          await tester.ensureVisible(tab);
          await tester.pumpAndSettle();
          await tester.tap(tab);
          await tester.pumpAndSettle();
        }

        await tapTab(0);
        expect(find.text('summary tab content'), findsOneWidget);
        await tapTab(SalesUnitsTab.print.index);
        expect(find.text('print tab content'), findsOneWidget);
        await tapTab(4);
        expect(find.text('quantity tab content'), findsOneWidget);
        await tapTab(1);
        expect(find.text('variants tab content'), findsOneWidget);
        await tapTab(2);
        expect(find.text('price tab content'), findsOneWidget);
        await tapTab(3);
        expect(find.text('barcode tab content'), findsOneWidget);
        await tapTab(3);

        expect(
          selected,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.barcodes,
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('sales navigation opens pricing tab ($locale)', (tester) async {
      useTranslations(locale);
      ProductDetailsLocation? selected;
      await tester.pumpWidget(
        buildTestApp(
          locale: locale,
          home: Scaffold(
            body: ProductDetailsPageBody.buildSalesUnitsTabs(
              selected: const ProductDetailsLocation(
                tab: ProductDetailsTab.variants,
              ),
              onNavigate: (location) => selected = location,
              toolbar: const SizedBox.shrink(),
              summaryContent: const Text('summary tab content'),
              variantsContent: const Text('variants tab content'),
              priceContent: const Text('price tab content'),
              barcodeContent: const Text('barcode tab content'),
              printContent: const Text('print tab content'),
              quantityContent: const Text('quantity tab content'),
            ),
          ),
        ),
      );
      expect(find.byType(Tab), findsNWidgets(SalesUnitsTab.values.length));
      await tester.tap(find.byType(Tab).at(2));
      await tester.pumpAndSettle();
      expect(
        selected,
        const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dirty variants and barcode tabs expose dirty markers', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductDetailsPageBody.buildSalesUnitsTabs(
            selected: const ProductDetailsLocation(
              tab: ProductDetailsTab.variants,
            ),
            onNavigate: (_) {},
            toolbar: const SizedBox.shrink(),
            summaryContent: const SizedBox.shrink(),
            variantsContent: const SizedBox.shrink(),
            priceContent: const SizedBox.shrink(),
            barcodeContent: const SizedBox.shrink(),
            printContent: const Text('print tab content'),
            quantityContent: const SizedBox.shrink(),
            variantsDirty: true,
            barcodesDirty: true,
          ),
        ),
      ),
    );

    final tabs = tester.widget<AppTabs>(find.byType(AppTabs)).tabs;
    expect(tabs.map((tab) => tab.dirty).toList(), [
      false,
      true,
      false,
      true,
      false,
      false,
    ]);
    expect(tester.takeException(), isNull);
  });

  test('all sales tabs round-trip through their locations', () {
    for (final tab in SalesUnitsTab.values) {
      final location = ProductDetailsSalesTabsMapper.locationForTab(tab);
      expect(ProductDetailsSalesTabsMapper.tabFromLocation(location), tab);
    }
    expect(
      ProductDetailsSalesTabsMapper.tabFromLocation(
        const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
      ),
      SalesUnitsTab.barcode,
    );
    expect(
      ProductDetailsSalesTabsMapper.tabFromLocation(
        const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
      ),
      SalesUnitsTab.price,
    );
  });
}
