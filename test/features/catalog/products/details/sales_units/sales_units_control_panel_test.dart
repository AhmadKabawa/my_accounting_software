import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_task_catalog.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_primary_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('primary menu and task switcher use the same catalog', (
    tester,
  ) async {
    final view = SalesUnitsViewController(initialTab: SalesUnitsTab.price);
    final registry = ProductDraftRegistry();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: registry,
      salesUnitsViewController: view,
    );
    addTearDown(scope.dispose);
    addTearDown(registry.dispose);
    scope.salesUnitsPanelOpeners[SalesUnitsTab.price] = (_) {};
    final catalog = SalesUnitsTaskCatalog.tasksFor(SalesUnitsTab.price);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Column(
            children: [
              ProductSalesUnitsPrimaryHeader(scope: scope),
              Expanded(
                child: SalesUnitsControlPanel(
                  controller: view,
                  tab: SalesUnitsTab.price,
                  initialAction: SalesUnitsAction.generateBarcode,
                  items: const [],
                  tasks: [
                    for (final task in catalog)
                      SalesUnitsPanelTask(
                        action: task.action,
                        labelKey: task.label,
                        body: (_) => Text(task.action.name),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final menu = tester.widget<AppMenu>(find.byType(AppMenu));
    final toolbar = tester.widget<AppSplitButton>(find.byType(AppSplitButton));
    expect(
      menu.entries.map((entry) => entry.label),
      toolbar.entries.map((entry) => entry.label),
    );
    expect(menu.labelKey, catalog.first.label);
    expect(find.text(SalesUnitsAction.price.name), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('visible shortcut selects only filtered visible rows', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    final items = [
      SalesUnitsPanelItem(
        row: const SalesUnitsSelectionRow(key: SavedSalesUnitsRowKey(1)),
        label: 'Visible one',
        isVisible: true,
      ),
      SalesUnitsPanelItem(
        row: const SalesUnitsSelectionRow(key: SavedSalesUnitsRowKey(2)),
        label: 'Hidden row',
        isVisible: false,
      ),
      SalesUnitsPanelItem(
        row: const SalesUnitsSelectionRow(key: SavedSalesUnitsRowKey(3)),
        label: 'Visible two',
        isVisible: true,
      ),
    ];
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: SalesUnitsControlPanel(
            controller: controller,
            items: items,
            tasks: [
              SalesUnitsPanelTask(
                action: SalesUnitsAction.status,
                labelKey: SalesUnitsKeys.bulkActivate,
                body: (_) => const Text('task'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Visible'));
    await tester.pump();
    expect(controller.state.selectedRowKeys, {'id:1', 'id:3'});
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 800.0, 1024.0, 1366.0]) {
    testWidgets(
      'panel and selection entry render without overflow at $width px',
      (tester) async {
        setScreenSize(tester, Size(width, 900));
        final controller = SalesUnitsViewController();
        var opened = 0;
        final items = [
          for (var id = 1; id <= 8; id++)
            SalesUnitsPanelItem(
              row: SalesUnitsSelectionRow(key: SavedSalesUnitsRowKey(id)),
              label: 'Variant $id',
              color: id.isEven ? 'Blue' : 'Red',
              size: 'M',
            ),
        ];

        await tester.pumpWidget(
          buildTestApp(
            home: Scaffold(
              body: Column(
                children: [
                  Expanded(
                    child: SalesUnitsControlPanel(
                      controller: controller,
                      items: items,
                      tasks: [
                        SalesUnitsPanelTask(
                          action: SalesUnitsAction.status,
                          labelKey: SalesUnitsKeys.bulkActivate,
                          body: (plan) => Text('Impact ${plan.targets.length}'),
                        ),
                      ],
                    ),
                  ),
                  SalesUnitsSelectionBar(
                    controller: controller,
                    onOpen: (_) => opened++,
                  ),
                ],
              ),
            ),
          ),
        );

        controller.setSelectedRowKeys({
          for (var id = 1; id <= 8; id++) SavedSalesUnitsRowKey(id).value,
        });
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Variant 8'), findsOneWidget);
        final chipViewport = tester.widget<SingleChildScrollView>(
          find
              .ancestor(
                of: find.text('Variant 8'),
                matching: find.byType(SingleChildScrollView),
              )
              .first,
        );
        expect(
          tester.getSize(find.byWidget(chipViewport)).height,
          lessThan(80),
        );
        if (width < 1200) {
          expect(find.text('8 selected'), findsOneWidget);
          await tester.tap(find.text('Actions').last);
          await tester.pump();
          expect(opened, 1);
          expect(controller.state.selectedRowKeys.length, 8);
        } else {
          expect(find.text('Actions'), findsNothing);
          expect(opened, 1);
          expect(controller.state.selectedRowKeys.length, 8);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
      },
    );
  }
}
