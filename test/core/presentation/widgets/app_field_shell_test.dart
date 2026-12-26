import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

import '../../../helpers/localized_app.dart';

void main() {
  for (final language in ['ar', 'en']) {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      testWidgets('field boxes align at $width in $language', (tester) async {
        final locale = Locale(language);
        useTranslations(locale);
        setScreenSize(tester, Size(width, 900));
        final text = TextEditingController();
        final amount = TextEditingController();
        addTearDown(text.dispose);
        addTearDown(amount.dispose);

        Widget pair(Widget first, Widget second) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );

        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            direction: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            home: Scaffold(
              body: Column(
                children: [
                  pair(
                    AppTextField(
                      key: const ValueKey('text'),
                      controller: text,
                      labelKey: CommonKeys.save,
                      isRequired: true,
                    ),
                    AppDatePickerField(
                      key: const ValueKey('date'),
                      label: CommonKeys.save,
                      value: null,
                      onChanged: (_) {},
                    ),
                  ),
                  pair(
                    AppEntityPicker<int>(
                      key: const ValueKey('entity'),
                      options: const [],
                      label: language == 'ar'
                          ? CommonKeys.save.ar
                          : CommonKeys.save.en,
                      helperText: 'Help',
                      errorText: 'Error',
                      onChanged: (_) {},
                    ),
                    SearchableDropdown<int>(
                      key: const ValueKey('dropdown'),
                      labelKey: CommonKeys.save,
                      options: const [1],
                      optionLabel: (value) => '$value',
                      value: null,
                      onChanged: (_) {},
                    ),
                  ),
                  pair(
                    AppMoneyInput.amount(
                      key: const ValueKey('money'),
                      controller: amount,
                      amountLabel: CommonKeys.save,
                    ),
                    AppFxRateField(
                      key: const ValueKey('fx'),
                      baseLabel: 'USD',
                      options: null,
                      selection: null,
                      reason: '',
                      onChanged: (_) {},
                      onReasonChanged: (_) {},
                      canManual: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        Rect box(String key, Type type) => tester.getRect(
          find
              .descendant(
                of: find.byKey(ValueKey(key)),
                matching: find.byType(type),
              )
              .first,
        );
        final controls = [
          (box('text', InputDecorator), box('date', InputDecorator)),
          (box('entity', AnimatedContainer), box('dropdown', InputDecorator)),
          (box('money', InputDecorator), box('fx', InputDecorator)),
        ];
        for (final (first, second) in controls) {
          expect(first.top, closeTo(second.top, 0.1));
          expect(first.height, closeTo(second.height, 0.1));
          expect(first.height, closeTo(controls.first.$1.height, 0.1));
        }
        expect(find.text('Error'), findsOneWidget);
        expect(find.text('Help'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
