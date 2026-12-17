import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets('price header uses a multi-select picker and selects all lists', (tester) async {
    useTranslations(const Locale('en'));
    const retail = ProductPricingPriceList(
      id: 1, name: 'Retail', currencyId: 1, currencyCode: 'USD',
      currencyName: 'US Dollar', priceType: 'retail', isDefault: true, isActive: true,
    );
    const wholesale = ProductPricingPriceList(
      id: 2, name: 'Wholesale', currencyId: 1, currencyCode: 'USD',
      currencyName: 'US Dollar', priceType: 'wholesale', isDefault: false, isActive: true,
    );
    Set<int> selected = {};
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: ProductPricingHeader(
            state: const ProductPricingState(
              loading: false, priceLists: [retail, wholesale], selectedPriceList: retail,
            ),
            selectedPriceListIds: selected,
            onPriceListIdsChanged: (value) => setState(() => selected = value),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(AppEntityPicker<int>), findsOneWidget);
    expect(find.text('Retail (USD)'), findsOneWidget);
    await tester.tap(find.descendant(
      of: find.byType(AppEntityPicker<int>),
      matching: find.byType(InkWell),
    ).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('2 Selected'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    // Selecting every available list is normalized to the empty = all query.
    expect(selected, isEmpty);
    expect(tester.takeException(), isNull);
  });

  test('price scope and selected row state survive switching to another tab and back', () {
    final controller = SalesUnitsViewController(initialTab: SalesUnitsTab.price);
    addTearDown(controller.dispose);
    controller
      ..setPriceListFilter({2})
      ..setSelectedRowKeys({'id:10', 'id:11'});
    controller.setTab(SalesUnitsTab.barcode, canViewCosts: true);
    expect(controller.state.activeTab, SalesUnitsTab.barcode);
    controller.setTab(SalesUnitsTab.price, canViewCosts: true);
    expect(controller.state.activeTab, SalesUnitsTab.price);
    expect(controller.state.query.priceListIds, {2});
    expect(controller.state.selectedRowKeys, {'id:10', 'id:11'});
  });
}
