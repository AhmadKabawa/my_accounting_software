import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_attribute_labels.dart';

import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets(
    'localizes every supported attribute data type and preserves unknown values',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  for (final type in [
                    'text',
                    'number',
                    'boolean',
                    'date',
                    'json',
                    'option',
                    'custom',
                  ])
                    AppText.raw(attributeDataTypeLabel(context, type)),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Number'), findsOneWidget);
      expect(find.text('Boolean'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('JSON'), findsOneWidget);
      expect(find.text('Option set'), findsOneWidget);
      expect(find.text('custom'), findsOneWidget);
    },
  );
  Future<void> verifyLocalizedSearch(
    WidgetTester tester, {
    required Locale locale,
    required TextDirection direction,
    required String query,
  }) async {
    useTranslations(locale);
    await tester.pumpWidget(
      buildTestApp(
        direction: direction,
        home: Scaffold(
          body: Builder(
            builder: (context) =>
                ProductTypeLinkDataTable<ProductTypeAttributeLink>(
                  rows: const [
                    ProductTypeAttributeLink(
                      attributeId: 7,
                      name: 'Material',
                      code: 'MAT',
                      dataType: 'text',
                      isRequired: false,
                      sortOrder: 1,
                    ),
                  ],
                  columns: [
                    DataTableColumn<ProductTypeAttributeLink>(
                      labelKey: ProductTypesKeys.attributes,
                      cellBuilder: (_, item) => AppText.raw(item.name),
                    ),
                  ],
                  rowId: (item) => item.attributeId,
                  searchText: (item) =>
                      '${item.name} ${item.code} ${attributeDataTypeLabel(context, item.dataType)}',
                  compare: (a, b, key) => a.name.compareTo(b.name),
                ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField), query);
    await tester.pumpAndSettle();
    expect(find.text('Material'), findsOneWidget);
  }

  testWidgets('attribute type search uses the translated English label', (
    tester,
  ) async {
    await verifyLocalizedSearch(
      tester,
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      query: AttributesKeys.text.en,
    );
  });

  testWidgets('attribute type search uses the translated Arabic label', (
    tester,
  ) async {
    await verifyLocalizedSearch(
      tester,
      locale: const Locale('ar'),
      direction: TextDirection.rtl,
      query: AttributesKeys.text.ar,
    );
  });
}
