import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';

import '../../../helpers/localized_app.dart';

void main() {
  const options = [
    AppChipOption<int>(value: 1, label: 'Red'),
    AppChipOption<int>(value: 2, label: 'Green'),
    AppChipOption<int>(value: 3, label: 'Blue', enabled: false),
  ];

  setUp(() => useTranslations(const Locale('en')));

  Widget host(Widget child) => buildTestApp(
    direction: TextDirection.ltr,
    home: Scaffold(body: child),
  );

  testWidgets('multiple mode toggles values', (tester) async {
    Set<int>? last;
    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {1},
          onChanged: (value) => last = value,
        ),
      ),
    );

    await tester.tap(find.text('Green'));
    expect(last, {1, 2});

    await tester.tap(find.text('Red'));
    expect(last, <int>{});
  });

  testWidgets('single mode replaces and clears', (tester) async {
    Set<int>? last;
    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {1},
          multiple: false,
          onChanged: (value) => last = value,
        ),
      ),
    );

    await tester.tap(find.text('Green'));
    expect(last, {2});

    await tester.tap(find.text('Red'));
    expect(last, <int>{});
  });

  testWidgets('maxSelected ignores extra taps', (tester) async {
    Set<int>? last;
    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {1},
          maxSelected: 1,
          onChanged: (value) => last = value,
        ),
      ),
    );

    await tester.tap(find.text('Green'));
    expect(last, isNull);
  });

  testWidgets('a disabled option or widget never reports', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {},
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Blue'));
    expect(calls, 0);

    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {},
          enabled: false,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Red'));
    expect(calls, 0);
  });

  testWidgets('selected chips show a check mark', (tester) async {
    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {2},
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.byIcon(Icons.check_outlined), findsOneWidget);
  });

  testWidgets('search filters locally and shows the empty text', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        AppChipSelect<int>(
          options: options,
          selected: const {},
          searchable: true,
          onChanged: (_) {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'gre');
    await tester.pump();
    expect(find.text('Green'), findsOneWidget);
    expect(find.text('Red'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'zzz');
    await tester.pump();
    expect(find.text('Green'), findsNothing);
    expect(find.byType(Wrap), findsNothing);
  });
}
