import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_attribute_labels.dart';

import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('localizes every supported attribute data type and preserves unknown values', (
    tester,
  ) async {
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
  });
}
