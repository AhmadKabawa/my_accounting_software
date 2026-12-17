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


  testWidgets('visible shortcut selects only filtered visible rows', (tester) async {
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
    await tester.pumpWidget(buildTestApp(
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
    ));
    await tester.tap(find.text('Visible'));
    await tester.pump();
    expect(controller.state.selectedRowKeys, {'id:1', 'id:3'});
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 800.0, 1024.0, 1366.0]) {
    testWidgets('panel and selection entry render without overflow at $width px', (tester) async {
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
      expect(find.text('+2'), findsOneWidget);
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
    });
  }
}
