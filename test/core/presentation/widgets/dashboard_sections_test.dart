import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_count_chart/app_count_chart.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  testWidgets(
    'dashboard sections have one scroll and readable proportional counts',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          home: const Scaffold(
            body: DashboardTemplate.sections(
              titleKey: CommonKeys.save,
              subtitle: Text('A'),
              action: Text('B'),
              child: AppCountChart(
                points: [
                  CountPoint(label: 'M', fullLabel: 'Monday', value: 0),
                  CountPoint(label: 'T', fullLabel: 'Tuesday', value: 5),
                  CountPoint(
                    label: 'W',
                    fullLabel: 'Wednesday',
                    value: 10,
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(find.bySemanticsLabel('Tuesday'), findsOneWidget);
      expect(
        tester
            .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
            .map((e) => e.heightFactor),
        [0, 0.5, 1],
      );
    },
  );
  testWidgets('large values use complete labels and no clipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: const Scaffold(
          body: AppCountChart(
            points: [
              CountPoint(label: 'M', fullLabel: 'Monday', value: 123456),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Monday'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'horizontal categories keep full names and a common zero baseline',
    (tester) async {
      for (final peak in [10, 0]) {
        await tester.pumpWidget(
          buildTestApp(
            direction: TextDirection.rtl,
            textScale: 1.6,
            home: Scaffold(
              body: AppCountChart(
                horizontal: true,
                points: [
                  CountPoint(
                    label: 'A',
                    fullLabel: 'Customer receipts',
                    value: peak ~/ 2,
                  ),
                  CountPoint(
                    label: 'B',
                    fullLabel: 'Supplier payments',
                    value: peak,
                  ),
                ],
              ),
            ),
          ),
        );
        expect(find.text('Customer receipts'), findsOneWidget);
        expect(find.bySemanticsLabel('Supplier payments'), findsOneWidget);
        expect(
          tester
              .widgetList<FractionallySizedBox>(
                find.byType(FractionallySizedBox),
              )
              .map((item) => item.widthFactor),
          peak == 0 ? [0, 0] : [0.5, 1],
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
