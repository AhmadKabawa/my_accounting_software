import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_link_data_table.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('linked rows sort locally by a scalar column', (
    tester,
  ) async {
    final rows = [
      const ProductTypeAttributeLink(
        attributeId: 1,
        name: 'Zebra',
        code: 'Z',
        dataType: 'text',
        isRequired: false,
        sortOrder: 1,
      ),
      const ProductTypeAttributeLink(
        attributeId: 2,
        name: 'Alpha',
        code: 'A',
        dataType: 'text',
        isRequired: false,
        sortOrder: 2,
      ),
    ];

    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: ProductTypeLinkDataTable<ProductTypeAttributeLink>(
          rows: rows,
          columns: [
            DataTableColumn(
              labelKey: ProductTypesKeys.attributes,
              sortKey: 'name',
              cellBuilder: (_, item) => AppText.raw(item.name),
            ),
          ],
          rowId: (item) => item.attributeId,
          searchText: (item) => '${item.name} ${item.code}',
          compareRows: (a, b, key) => a.name.compareTo(b.name),
          onRemoveSelected: (_) async {},
          rowActionsBuilder: null,
          canManage: false,
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('Zebra')).dy,
      lessThan(tester.getTopLeft(find.text('Alpha')).dy),
    );
    await tester.tap(find.text(ProductTypesKeys.attributes.en));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Zebra')).dy),
    );
  });

  testWidgets('linked rows support search, paging and bulk unlink', (
    tester,
  ) async {
    final rows = List.generate(
      10,
      (index) => ProductTypeAttributeLink(
        attributeId: index + 1,
        name: 'Attribute ${index + 1}',
        code: 'ATTR${index + 1}',
        dataType: 'text',
        isRequired: false,
        sortOrder: index + 1,
      ),
    );
    final removedIds = <int>[];

    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: ProductTypeLinkDataTable<ProductTypeAttributeLink>(
          rows: rows,
          columns: [
            DataTableColumn(
              labelKey: ProductTypesKeys.attributes,
              sortKey: 'name',
              cellBuilder: (_, item) => AppText.raw(item.name),
            ),
            DataTableColumn(
              labelKey: ProductTypesKeys.sortOrder,
              sortKey: 'sortOrder',
              cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
            ),
          ],
          rowId: (item) => item.attributeId,
          searchText: (item) => '${item.name} ${item.code}',
          compareRows: (a, b, key) => switch (key) {
            'name' => a.name.compareTo(b.name),
            'sortOrder' => a.sortOrder.compareTo(b.sortOrder),
            _ => 0,
          },
          onRemoveSelected: (items) async {
            removedIds.addAll(items.map((item) => item.attributeId));
          },
          rowActionsBuilder: null,
          canManage: true,
        ),
      ),
    );

    expect(find.text('Attribute 1'), findsOneWidget);
    expect(find.text('Attribute 9'), findsNothing);

    await tester.tap(find.byTooltip(ProductTypesKeys.nextPage.en));
    await tester.pumpAndSettle();
    expect(find.text('Attribute 9'), findsOneWidget);
    expect(find.text('Attribute 10'), findsOneWidget);

    final search = find.byType(TextField).first;
    await tester.enterText(search, 'Attribute 10');
    await tester.pumpAndSettle();
    expect(find.text('Attribute 10'), findsOneWidget);
    expect(find.text('Attribute 9'), findsNothing);

    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProductTypesKeys.removeSelectedLinks.en));
    await tester.pumpAndSettle();
    expect(
      find.text(ProductTypesKeys.removeSelectedLinksConfirmation.en),
      findsOneWidget,
    );
    await tester.tap(find.text(ProductTypesKeys.removeLink.en).last);
    await tester.pumpAndSettle();

    expect(removedIds, hasLength(8));
    expect(removedIds, containsAll([1, 2, 3, 4, 5, 6, 7, 8]));
    expect(tester.takeException(), isNull);
  });
}
