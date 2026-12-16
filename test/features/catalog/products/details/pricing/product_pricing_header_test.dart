import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets('price header exposes one all/selected scope control and emits changes', (tester) async {
    useTranslations(const Locale('en'));
    const retail = ProductPricingPriceList(
      id: 1,
      name: 'Retail',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'retail',
      isDefault: true,
      isActive: true,
    );
    const wholesale = ProductPricingPriceList(
      id: 2,
      name: 'Wholesale',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'wholesale',
      isDefault: false,
      isActive: true,
    );
    var showAll = true;
    int? selectedListId;
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: ProductPricingHeader(
            state: const ProductPricingState(
              loading: false,
              priceLists: [retail, wholesale],
              selectedPriceList: retail,
            ),
            showAllLists: showAll,
            onShowAllListsChanged: (value) => setState(() => showAll = value),
            onPriceListChanged: (value) => setState(() => selectedListId = value.id),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(AppChipSelect<String>), findsOneWidget);
    expect(find.text('All price lists'), findsOneWidget);
    expect(find.text('Selected list'), findsOneWidget);

    await tester.tap(find.text('Selected list'));
    await tester.pumpAndSettle();
    expect(showAll, isFalse);

    await tester.tap(find.text('All price lists'));
    await tester.pumpAndSettle();
    expect(showAll, isTrue);
    expect(selectedListId, isNull);
    expect(tester.takeException(), isNull);
  });

  test('price scope and selected row state survive switching to another tab and back', () {
    final controller = SalesUnitsViewController(initialTab: SalesUnitsTab.price);
    addTearDown(controller.dispose);
    controller
      ..setPriceListFilter(2)
      ..setSelectedRowKeys({'id:10', 'id:11'});
    controller.setTab(SalesUnitsTab.barcode, canViewCosts: true);
    expect(controller.state.activeTab, SalesUnitsTab.barcode);
    controller.setTab(SalesUnitsTab.price, canViewCosts: true);
    expect(controller.state.activeTab, SalesUnitsTab.price);
    expect(controller.state.query.priceListId, 2);
    expect(controller.state.selectedRowKeys, {'id:10', 'id:11'});
  });
}
