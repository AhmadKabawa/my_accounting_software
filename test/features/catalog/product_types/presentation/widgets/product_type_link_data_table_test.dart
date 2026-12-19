import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';

import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  Widget host() => buildTestApp(
    direction: TextDirection.ltr,
    home: Scaffold(
      body: ProductTypeLinkDataTable<String>(
        rows: List.generate(9, (index) => 'Link ${index + 1}'),
        columns: [
          DataTableColumn<String>(
            labelKey: ProductTypesKeys.attributes,
            sortKey: 'name',
            priority: DataTableColumnPriority.primary,
            cellBuilder: (_, row) => AppText.raw(row),
          ),
        ],
        rowId: (row) => row,
        searchText: (row) => row,
        compare: (a, b, key) => a.compareTo(b),
        onBulkRemove: (_) async {},
      ),
    ),
  );

  testWidgets('paginates locally at eight rows', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());

    expect(find.text('Link 8'), findsOneWidget);
    expect(find.text('Link 9'), findsNothing);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();

    expect(find.text('Link 9'), findsOneWidget);
    expect(find.text('Link 1'), findsNothing);
  });

  testWidgets('hides the pager on one page and shows the no-results state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductTypeLinkDataTable<String>(
            rows: const ['Only link'],
            columns: [
              DataTableColumn<String>(
                labelKey: ProductTypesKeys.attributes,
                cellBuilder: (_, row) => AppText.raw(row),
              ),
            ],
            rowId: (row) => row,
            searchText: (row) => row,
            compare: (a, b, key) => a.compareTo(b),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Previous page'), findsNothing);
    expect(find.byTooltip('Next page'), findsNothing);
    await tester.enterText(find.byType(TextFormField), 'Only');
    await tester.pumpAndSettle();
    expect(find.byTooltip(ProductTypesKeys.clearSearch.en), findsOneWidget);
    await tester.tap(find.byTooltip(ProductTypesKeys.clearSearch.en));
    await tester.pumpAndSettle();
    expect(find.text('Only link'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'not found');
    await tester.pumpAndSettle();
    expect(find.text(ProductTypesKeys.noMatchingLinks.en), findsOneWidget);
    expect(find.byType(AppDataTable<String>), findsNothing);
  });

  testWidgets('retains row selection when moving between pages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());

    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();

    expect(tester.widget<Checkbox>(find.byType(Checkbox).at(1)).value, isTrue);
  });
}
