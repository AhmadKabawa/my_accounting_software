import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  testWidgets('changing one selected id rebuilds only its row', (tester) async {
    final selection = ValueNotifier<Set<Object>>({});
    addTearDown(selection.dispose);
    final builds = <int, int>{};
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppDataTable<int>(
            columns: [
              DataTableColumn(
                labelKey: CatalogUiKeys.search,
                cellBuilder: (_, row) {
                  builds.update(row, (count) => count + 1, ifAbsent: () => 1);
                  return Text('Unit $row');
                },
              ),
            ],
            rows: const [1, 2, 3],
            rowId: (row) => row,
            showSelection: true,
            selectionListenable: selection,
            readSelectedIds: () => selection.value,
            onSelectionChanged: (ids) => selection.value = ids,
            pinFirstColumn: true,
          ),
        ),
      ),
    );
    final before = Map.of(builds);
    selection.value = {2};
    await tester.pump();
    expect(builds, {...before, 2: before[2]! + 1});
    expect(
      tester
          .widgetList<Checkbox>(find.byType(Checkbox))
          .where((box) => box.value == true),
      hasLength(1),
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets('first column stays pinned while scrolling $direction', (
      tester,
    ) async {
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          direction: direction,
          home: Scaffold(
            body: AppDataTable<int>(
              columns: [
                DataTableColumn(
                  labelKey: CatalogUiKeys.search,
                  cellBuilder: (_, _) => const Text('Identity'),
                ),
                for (var index = 1; index <= 6; index++)
                  DataTableColumn(
                    labelKey: CatalogUiKeys.select,
                    pinnedWidth: 140,
                    cellBuilder: (_, _) => Text('Value $index'),
                  ),
              ],
              rows: const [1],
              rowId: (row) => row,
              pinFirstColumn: true,
            ),
          ),
        ),
      );
      final viewport = find.byType(SingleChildScrollView);
      final identity = find.text('Identity');
      final before = tester.getTopLeft(identity).dx;
      final detailsBefore = tester.getTopLeft(find.text('Value 3')).dx;
      await tester.drag(
        viewport,
        Offset(direction == TextDirection.ltr ? -150 : 150, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(identity).dx, closeTo(before, 0.01));
      expect(
        tester.getTopLeft(find.text('Value 3')).dx,
        isNot(closeTo(detailsBefore, 0.01)),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('selected rows use the primary container palette', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppDataTable<int>(
            columns: [
              DataTableColumn<int>(
                labelKey: CatalogUiKeys.search,
                priority: DataTableColumnPriority.primary,
                cellBuilder: (_, row) => Text(row.toString()),
              ),
            ],
            rows: const [1, 2],
            rowId: (row) => row,
            selectedIds: const {1},
            onSelectionChanged: (_) {},
          ),
        ),
      ),
    );

    final context = tester.element(find.text('1'));
    final colors = Theme.of(context).colorScheme;
    final selectedRow = tester.widget<Material>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material && widget.color == colors.primaryContainer,
      ),
    );
    expect(selectedRow.color, colors.primaryContainer);
    final rowTextStyle = tester.widget<DefaultTextStyle>(
      find
          .ancestor(of: find.text('1'), matching: find.byType(DefaultTextStyle))
          .first,
    );
    expect(rowTextStyle.style.color, colors.onPrimaryContainer);
    final selectedCheckbox = tester.widget<Checkbox>(
      find.byWidgetPredicate(
        (widget) => widget is Checkbox && widget.value == true,
      ),
    );
    expect(selectedCheckbox.value, isTrue);
    expect(
      Theme.of(
        context,
      ).checkboxTheme.fillColor?.resolve({WidgetState.selected}),
      colors.primaryContainer,
    );
  });

  testWidgets('table header checkbox exposes a mixed tri-state for the page', (
    tester,
  ) async {
    Set<Object> selected = {1};
    await tester.pumpWidget(
      buildTestApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: AppDataTable<int>(
              columns: [
                DataTableColumn<int>(
                  labelKey: CatalogUiKeys.search,
                  priority: DataTableColumnPriority.primary,
                  cellBuilder: (_, row) => Text(row.toString()),
                ),
              ],
              rows: const [1, 2],
              rowId: (row) => row,
              selectedIds: selected,
              onSelectionChanged: (next) => setState(() => selected = next),
            ),
          ),
        ),
      ),
    );
    final header = tester.widget<Checkbox>(find.byType(Checkbox).first);
    expect(header.tristate, isTrue);
    expect(header.value, isNull);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(selected, {1, 2});
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
  });
}
