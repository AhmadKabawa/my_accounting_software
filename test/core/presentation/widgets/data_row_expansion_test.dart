import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';

import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('lazy expansion stays scoped in all modes and viewports', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      for (final direction in TextDirection.values) {
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          for (final mode in AppViewMode.values) {
            var calls = <int>[];
            Future<void> pump(Set<Object> expanded) => tester.pumpWidget(
              buildTestApp(
                direction: direction,
                theme: theme,
                home: Scaffold(
                  body: AppDataView<int>(
                    columns: [
                      DataTableColumn(
                        labelKey: CatalogUiKeys.search,
                        cellBuilder: (_, row) => Text('record $row'),
                      ),
                    ],
                    rows: const [1, 2],
                    rowId: (row) => row,
                    mode: mode,
                    cardBuilder: (_, row) => Text('record $row'),
                    gridItemBuilder: (_, row) => Text('record $row'),
                    expansion: DataRowExpansion(
                      expandedIds: expanded,
                      builder: (_, row) {
                        calls.add(row);
                        return Text('detail $row');
                      },
                    ),
                  ),
                ),
              ),
            );
            await pump({});
            expect(calls, isEmpty);
            await pump({1});
            expect(find.text('detail 1'), findsOneWidget);
            expect(find.text('detail 2'), findsNothing);
            expect(calls, isNotEmpty);
            expect(calls.every((row) => row == 1), isTrue);
            await pump({});
            expect(find.text('detail 1'), findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      }
    }
  });
}
