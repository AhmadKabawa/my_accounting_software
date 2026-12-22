import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sales_units/price_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_frame.dart';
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

const _sampleRow = SalesUnitsTableRow<Object>(
  key: SavedSalesUnitsRowKey(41),
  data: Object(),
  isActive: true,
  identityLabel: 'Blue M',
  colorName: 'Blue',
  sizeName: 'M',
  sku: 'SKU-41',
  price: '12',
);

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'all four tabs use the same frame and render their state in its body',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));
      final view = SalesUnitsViewController();
      final controller = SalesUnitsTableController(viewController: view);
      addTearDown(view.dispose);
      addTearDown(controller.dispose);

      final columns = {
        SalesUnitsTab.variants: VariantsBarcodeQuantityColumnSets.variants(
          canManage: true,
        ),
        SalesUnitsTab.price: buildPriceSalesUnitsColumnSet(canViewCosts: true),
        SalesUnitsTab.barcode: VariantsBarcodeQuantityColumnSets.barcode(),
        SalesUnitsTab.quantity: VariantsBarcodeQuantityColumnSets.quantity(),
      };
      (BoxDecoration, EdgeInsetsGeometry)? firstFrame;
      for (final (index, tab) in columns.keys.indexed) {
        await tester.pumpWidget(
          buildTestApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SalesUnitsTable<SalesUnitsTableRow<Object>>(
                  tab: tab,
                  columnSet: columns[tab]!,
                  rows: index == 0 ? const [_sampleRow] : const [],
                  rowKeyFor: (row) => row.key,
                  controller: controller,
                  loading: index == 1,
                  emptyState: const Text('Empty units'),
                  errorState: index == 3 ? const Text('Failed to load') : null,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final frame = find.byType(SalesUnitsTableFrame);
        final box = tester.widget<DecoratedBox>(
          find.descendant(of: frame, matching: find.byType(DecoratedBox)).first,
        );
        final padding = tester.widget<Padding>(
          find.descendant(of: frame, matching: find.byType(Padding)).first,
        );
        final geometry = (box.decoration as BoxDecoration, padding.padding);
        firstFrame ??= geometry;
        expect(geometry, firstFrame, reason: tab.name);
        final status = switch (index) {
          0 => find.text('SKU-41'),
          1 => find.byType(AppSkeleton),
          2 => find.text('Empty units'),
          _ => find.text('Failed to load'),
        };
        expect(find.descendant(of: frame, matching: status), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'table loads batches and resets the batch on search and filters',
    (tester) async {
      final view = SalesUnitsViewController();
      final controller = SalesUnitsTableController(viewController: view);
      addTearDown(view.dispose);
      addTearDown(controller.dispose);
      final rows = [
        for (var index = 1; index <= 120; index++)
          SalesUnitsTableRow<Object>(
            key: SavedSalesUnitsRowKey(index),
            data: const Object(),
            identityLabel: 'Unit $index',
            isActive: true,
          ),
      ];
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SalesUnitsTable(
                columnSet: VariantsBarcodeQuantityColumnSets.variants(
                  canManage: true,
                ),
                rows: rows,
                rowKeyFor: (row) => row.key,
                controller: controller,
              ),
            ),
          ),
        ),
      );
      int batchSize() => tester
          .widget<AppDataTable<SalesUnitsTableRow<Object>>>(
            find.byType(AppDataTable<SalesUnitsTableRow<Object>>),
          )
          .rows
          .length;
      expect(batchSize(), 50);
      final more = find.text('Show more');
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pump();
      expect(batchSize(), 100);
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pump();
      expect(batchSize(), 120);
      expect(more, findsNothing);
      view.setSearch('Unit');
      await tester.pump();
      expect(batchSize(), 50);
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pump();
      view.setStatusFilter(SalesUnitsStatusFilter.active);
      await tester.pump();
      expect(batchSize(), 50);
      expect(
        controller.visibleRowKeysFor(SalesUnitsTab.variants),
        hasLength(120),
      );
    },
  );

  testWidgets('the page handles vertical scrolling for the sales-units table', (
    tester,
  ) async {
    final view = SalesUnitsViewController();
    final controller = SalesUnitsTableController(viewController: view);
    final scroll = ScrollController();
    addTearDown(view.dispose);
    addTearDown(controller.dispose);
    addTearDown(scroll.dispose);
    final rows = [
      for (var id = 1; id <= 24; id++)
        SalesUnitsTableRow<Object>(
          key: SavedSalesUnitsRowKey(id),
          identityLabel: 'Unit $id',
          isActive: true,
        ),
    ];
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scroll,
            child: SalesUnitsTable(
              columnSet: VariantsBarcodeQuantityColumnSets.variants(
                canManage: true,
              ),
              rows: rows,
              rowKeyFor: (row) => row.key,
              controller: controller,
            ),
          ),
        ),
      ),
    );
    final vertical = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable &&
          axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
    );
    expect(vertical, findsOneWidget);
    await tester.drag(vertical, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
    expect(tester.takeException(), isNull);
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
    expect(received[SalesUnitsTab.quantity], isNull);
    expect(received[SalesUnitsTab.print], SalesUnitsAction.labels);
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
    final controller = SalesUnitsViewController(
      initialTab: SalesUnitsTab.quantity,
    );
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
    final tableController = SalesUnitsTableController(
      viewController: controller,
    );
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
    expect(
      find.byTooltip(SalesUnitsKeys.bulkSkipDraftRequiresSave.en),
      findsOneWidget,
    );
    final disabledCheckboxes = tester.widgetList<Checkbox>(
      find.byType(Checkbox),
    );
    expect(disabledCheckboxes, isNotEmpty);
    expect(
      disabledCheckboxes.every((checkbox) => checkbox.onChanged == null),
      isTrue,
    );

    controller.toggleSelectionMode();
    await tester.pumpAndSettle();
    final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
    expect(checkboxes, isNotEmpty);
    expect(checkboxes.every((checkbox) => checkbox.onChanged != null), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('row tap toggles its selection while selection mode is active', (
    tester,
  ) async {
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
    await tester.pumpWidget(
      buildTestApp(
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
      ),
    );
    await tester.pump();
    await tester.tap(find.text('SKU-TAP').first);
    await tester.pump();
    expect(viewController.state.selectedRowKeys, contains(row.key.value));
    await tester.tap(find.text('SKU-TAP').first);
    await tester.pump();
    expect(
      viewController.state.selectedRowKeys,
      isNot(contains(row.key.value)),
    );
    expect(viewController.state.selectionMode, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone long press enters shared selection and selects the row', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    final controller = SalesUnitsViewController();
    final tableController = SalesUnitsTableController(
      viewController: controller,
    );
    addTearDown(tableController.dispose);
    addTearDown(controller.dispose);
    const variant = ProductVariantPricing(
      variantId: 7,
      sku: 'SKU-LONG',
      colorName: 'Blue',
      sizeName: 'Large',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NONE',
      quantityOnHand: '5',
    );
    await tester.pumpWidget(
      buildTestApp(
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
      ),
    );
    await tester.longPress(find.text('SKU-LONG'));
    await tester.pumpAndSettle();
    expect(controller.state.selectionMode, isTrue);
    expect(controller.state.selectedRowKeys, contains('id:7'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'desktop double tap enters shared selection and selects the row',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));
      final controller = SalesUnitsViewController();
      final tableController = SalesUnitsTableController(
        viewController: controller,
      );
      addTearDown(tableController.dispose);
      addTearDown(controller.dispose);
      const variant = ProductVariantPricing(
        variantId: 8,
        sku: 'SKU-DOUBLE',
        colorName: 'Black',
        sizeName: 'Medium',
        isActive: true,
        hasFuturePrice: false,
        priceSource: 'NONE',
        quantityOnHand: '2',
      );
      await tester.pumpWidget(
        buildTestApp(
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
        ),
      );
      await tester.tap(find.text('SKU-DOUBLE'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.text('SKU-DOUBLE'));
      await tester.pumpAndSettle();
      expect(controller.state.selectionMode, isTrue);
      expect(controller.state.selectedRowKeys, contains('id:8'));
      expect(tester.takeException(), isNull);
    },
  );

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

    expect(find.text(SalesUnitsKeys.readOnlyTabNotice.en), findsNothing);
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
