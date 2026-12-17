import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_widths.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/columns/variants_barcode_quantity_column_sets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('shared table rectangle stays fixed across tabs and loading', (tester) async {
    setScreenSize(tester, const Size(1366, 900));
    final viewController = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(viewController: viewController);
    addTearDown(tableController.dispose);
    addTearDown(viewController.dispose);
    var loading = false;
    var emptyWhileLoading = false;
    var tab = SalesUnitsTab.variants;
    const row = SalesUnitsTableRow<Object>(
      key: SavedSalesUnitsRowKey(41),
      data: Object(),
      isActive: true,
      identityLabel: 'Blue · M',
      colorName: 'Blue',
      sizeName: 'M',
      sku: 'SKU-41',
      price: '12',
    );
    final columnSet = SalesUnitsColumnSet<SalesUnitsTableRow<Object>>(
      identityColumn: salesUnitsIdentityColumn<Object>(),
      columns: [
        SalesUnitsColumn<SalesUnitsTableRow<Object>>(
          id: 'value',
          titleKey: SalesUnitsKeys.identityColumn,
          width: SalesUnitsColumnWidths.standard,
          controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
          displayCellBuilder: (context, row) => Text(row.price ?? ''),
        ),
      ],
    );
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () => setState(() {
                  loading = true;
                  emptyWhileLoading = false;
                }),
                child: const Text('Refresh'),
              ),
              TextButton(
                onPressed: () => setState(() {
                  tab = SalesUnitsTab.price;
                  loading = true;
                  emptyWhileLoading = true;
                }),
                child: const Text('Change tab'),
              ),
              Expanded(
                child: SalesUnitsTable<SalesUnitsTableRow<Object>>(
                  tab: tab,
                  columnSet: columnSet,
                  rows: emptyWhileLoading ? const [] : const [row],
                  rowKeyFor: (value) => value.key,
                  controller: tableController,
                  loading: loading,
                ),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    final tableFinder = find.byKey(const ValueKey('sales-units-table-viewport'));
    final initial = tester.getRect(tableFinder);
    await tester.tap(find.text('Refresh'));
    await tester.pump();
    expect(tester.getRect(tableFinder).size, initial.size);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.tap(find.text('Change tab'));
    await tester.pump();
    expect(tester.getRect(tableFinder).size, initial.size);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('vertical scroll offset follows the active tab instead of resetting', () {
    final viewController = SalesUnitsViewController(initialTab: SalesUnitsTab.variants);
    final tableController = SalesUnitsTableController(viewController: viewController);
    addTearDown(tableController.dispose);
    addTearDown(viewController.dispose);

    tableController.restoreVerticalOffsetFor(SalesUnitsTab.variants, 184);
    tableController.restoreVerticalOffsetFor(SalesUnitsTab.price, 32);
    viewController.setTab(SalesUnitsTab.price, canViewCosts: true);
    expect(tableController.verticalOffsetFor(SalesUnitsTab.price), 184);
    viewController.setTab(SalesUnitsTab.quantity, canViewCosts: true);
    expect(tableController.verticalOffsetFor(SalesUnitsTab.quantity), 184);
  });

  test('primary action invokes the matching tab opener with its action', () {
    final received = <SalesUnitsTab, SalesUnitsAction?>{};
    final openers = <SalesUnitsTab, void Function(SalesUnitsAction?)>{
      for (final tab in SalesUnitsTab.values)
        tab: (action) => received[tab] = action,
    };
    for (final tab in SalesUnitsTab.values) {
      invokeSalesUnitsPanelOpener(tab, openers);
    }
    expect(received[SalesUnitsTab.variants], isNull);
    expect(received[SalesUnitsTab.price], SalesUnitsAction.price);
    expect(received[SalesUnitsTab.barcode], SalesUnitsAction.generateBarcode);
    expect(received[SalesUnitsTab.quantity], SalesUnitsAction.labels);
    expect(received[SalesUnitsTab.summary], isNull);
  });

  testWidgets('quantity tab denies access without inventory.view', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(),
            canViewInventory: false,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(
      find.text(SalesUnitsKeys.quantityPermissionDenied.en),
      findsOneWidget,
    );
    expect(find.text(SalesUnitsKeys.availableQtyColumn.en), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('out-of-stock excludes unknown quantities', (tester) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    controller.setQuantityFilter(SalesUnitsQuantityFilter.outOfStock);
    const unknown = ProductVariantPricing(
      variantId: 8,
      sku: 'SKU-UNKNOWN',
      colorName: 'Unknown',
      sizeName: 'Size',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NONE',
      quantityOnHand: null,
    );
    const zero = ProductVariantPricing(
      variantId: 9,
      sku: 'SKU-ZERO',
      colorName: 'Zero',
      sizeName: 'Size',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NONE',
      quantityOnHand: '0',
    );

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(variants: [unknown, zero]),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('SKU-UNKNOWN'), findsNothing);
    expect(find.textContaining('SKU-ZERO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quantity shared table shows checkboxes only in selection mode', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(viewController: controller);
    addTearDown(tableController.dispose);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            tableController: tableController,
            pendingDraftRows: const [
              {
                'temp_id': 'draft-quantity-1',
                'product_color_name': 'Blue',
                'size_name': 'Large',
                'sku': 'SKU-DRAFT-QTY',
                'is_active': true,
              },
            ],
            state: const ProductPricingState(),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.text('SKU-DRAFT-QTY'), findsOneWidget);
    expect(find.byTooltip(SalesUnitsKeys.bulkSkipDraftRequiresSave.en), findsOneWidget);
    final disabledCheckboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
    expect(disabledCheckboxes, isNotEmpty);
    expect(disabledCheckboxes.every((checkbox) => checkbox.onChanged == null), isTrue);

    controller.toggleSelectionMode();
    await tester.pumpAndSettle();
    final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
    expect(checkboxes, isNotEmpty);
    expect(checkboxes.every((checkbox) => checkbox.onChanged != null), isTrue);
    expect(tester.takeException(), isNull);
  });


  testWidgets('row tap toggles its selection while selection mode is active', (tester) async {
    setScreenSize(tester, const Size(1366, 900));
    final viewController = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(
      viewController: viewController,
    );
    addTearDown(tableController.dispose);
    addTearDown(viewController.dispose);
    viewController.toggleSelectionMode();
    const row = SalesUnitsTableRow<Object>(
      key: SavedSalesUnitsRowKey(9),
      data: Object(),
      isActive: true,
      identityLabel: 'SKU-TAP',
      sku: 'SKU-TAP',
    );
    final columnSet = SalesUnitsColumnSet<SalesUnitsTableRow<Object>>(
      identityColumn: salesUnitsIdentityColumn<Object>(),
      columns: [
        SalesUnitsColumn<SalesUnitsTableRow<Object>>(
          id: 'quantity',
          titleKey: SalesUnitsKeys.availableQtyColumn,
          width: SalesUnitsColumnWidths.standard,
          controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
          displayCellBuilder: (context, value) => const Text('1'),
        ),
      ],
    );
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: SalesUnitsTable<SalesUnitsTableRow<Object>>(
          tab: SalesUnitsTab.quantity,
          columnSet: columnSet,
          rows: const [row],
          rowKeyFor: (value) => value.key,
          controller: tableController,
          loading: false,
        ),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('SKU-TAP').first);
    await tester.pump();
    expect(
      viewController.state.selectedRowKeys,
      contains(row.key.value),
    );
    await tester.tap(find.text('SKU-TAP').first);
    await tester.pump();
    expect(
      viewController.state.selectedRowKeys,
      isNot(contains(row.key.value)),
    );
    expect(viewController.state.selectionMode, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone long press enters shared selection and selects the row', (tester) async {
    setScreenSize(tester, const Size(390, 844));
    final controller = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(viewController: controller);
    addTearDown(tableController.dispose);
    addTearDown(controller.dispose);
    const variant = ProductVariantPricing(
      variantId: 7, sku: 'SKU-LONG', colorName: 'Blue', sizeName: 'Large',
      isActive: true, hasFuturePrice: false, priceSource: 'NONE', quantityOnHand: '5',
    );
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: ProductQuantitySalesUnitsTab(
          controller: controller,
          tableController: tableController,
          state: const ProductPricingState(variants: [variant]),
          canViewInventory: true,
          onRetry: () {},
        ),
      ),
    ));
    await tester.longPress(find.text('SKU-LONG'));
    await tester.pumpAndSettle();
    expect(controller.state.selectionMode, isTrue);
    expect(controller.state.selectedRowKeys, contains('id:7'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop double tap enters shared selection and selects the row', (tester) async {
    setScreenSize(tester, const Size(1366, 900));
    final controller = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(viewController: controller);
    addTearDown(tableController.dispose);
    addTearDown(controller.dispose);
    const variant = ProductVariantPricing(
      variantId: 8, sku: 'SKU-DOUBLE', colorName: 'Black', sizeName: 'Medium',
      isActive: true, hasFuturePrice: false, priceSource: 'NONE', quantityOnHand: '2',
    );
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: ProductQuantitySalesUnitsTab(
          controller: controller,
          tableController: tableController,
          state: const ProductPricingState(variants: [variant]),
          canViewInventory: true,
          onRetry: () {},
        ),
      ),
    ));
    await tester.tap(find.text('SKU-DOUBLE'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('SKU-DOUBLE'));
    await tester.pumpAndSettle();
    expect(controller.state.selectionMode, isTrue);
    expect(controller.state.selectedRowKeys, contains('id:8'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('quantity tab is read-only and displays available stock', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    const variant = ProductVariantPricing(
      variantId: 7,
      sku: 'SKU-7',
      colorName: 'Blue',
      sizeName: 'Large',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NO_RULE',
      quantityOnHand: '5',
    );

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(variants: [variant]),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.text(SalesUnitsKeys.readOnlyTabNotice.en), findsOneWidget);
    final quantitySpec = VariantsBarcodeQuantityColumnSets.quantitySpec();
    expect(quantitySpec.primaryActionControl.enabled, isFalse);
    expect(
      quantitySpec.primaryActionControl.disabledReasonKey,
      SalesUnitsKeys.readOnlyTabNotice,
    );
    expect(find.byType(AppMatrixEditor), findsNothing);
    expect(find.text('5'), findsOneWidget);
    expect(find.byType(AppMatrixEditor), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
