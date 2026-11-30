import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';

import '../../../helpers/localized_app.dart';

void main() {
  const steps = [
    AppStep(label: CommonKeys.cancel),
    AppStep(label: CommonKeys.confirm),
    AppStep(label: CommonKeys.cancel),
  ];

  setUp(() => useTranslations(const Locale('en')));

  Widget host(Widget child) => buildTestApp(
    direction: TextDirection.ltr,
    home: Scaffold(body: child),
  );

  testWidgets('shows a number for current/upcoming and a check for done', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const AppStepper(steps: steps, currentIndex: 1)),
    );

    expect(find.text('1'), findsNothing);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byIcon(Icons.check_outlined), findsOneWidget);
  });

  testWidgets('only completed steps are tappable', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(
      host(AppStepper(steps: steps, currentIndex: 1, onStepTap: taps.add)),
    );

    await tester.tap(find.byType(InkWell));
    expect(taps, [0]);

    await tester.tap(find.text('3'));
    expect(taps, [0]);
  });

  testWidgets('announces position, title and status', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(const AppStepper(steps: steps, currentIndex: 0)),
    );

    expect(
      find.bySemanticsLabel(RegExp(r'Step 1 of 3, .*, Current step')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('an out-of-range index is clamped', (tester) async {
    await tester.pumpWidget(
      host(const AppStepper(steps: steps, currentIndex: 9)),
    );

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.check_outlined), findsNWidgets(2));
  });

  testWidgets('an error step shows the error glyph', (tester) async {
    await tester.pumpWidget(
      host(
        const AppStepper(
          steps: [
            AppStep(label: CommonKeys.cancel, hasError: true),
            AppStep(label: CommonKeys.confirm),
          ],
          currentIndex: 1,
        ),
      ),
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });
}
