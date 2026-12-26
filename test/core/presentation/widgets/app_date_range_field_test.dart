import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'a shortcut edits the inclusive range and commits only on confirm',
    (tester) async {
      useTranslations(const Locale('en'));
      DateTimeRange? value;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppDateRangeField(
                value: value,
                today: DateTime(2026, 1, 12),
                onChanged: (range) => setState(() => value = range),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();
      await tester.tap(find.text(DatePickerKeys.previousMonth.en));
      await tester.pumpAndSettle();
      expect(value, isNull);
      await tester.tap(find.text(CommonKeys.confirm.en));
      await tester.pumpAndSettle();
      expect(value?.start, DateTime(2025, 12));
      expect(value?.end, DateTime(2025, 12, 31));
      await tester.tap(find.byTooltip(DatePickerKeys.clear.en));
      expect(value, isNull);
    },
  );
  testWidgets('a one-sided range remains one-sided on confirmation', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    DateTime? start = DateTime(2026, 1, 12);
    DateTime? end;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => AppDateRangeField.openEnded(
              start: start,
              end: end,
              onDatesChanged: (from, through) => setState(() {
                start = from;
                end = through;
              }),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CommonKeys.confirm.en));
    await tester.pumpAndSettle();
    expect(start, DateTime(2026, 1, 12));
    expect(end, isNull);
    await tester.tap(find.byTooltip(DatePickerKeys.clear.en));
    expect(start, isNull);
  });
}
