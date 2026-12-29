import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';

import '../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  Widget host({int? selectedIndex, bool dirty = false, ValueChanged<int>? on}) {
    return buildTestApp(
      direction: TextDirection.ltr,
      home: Scaffold(
        body: AppTabs(
          selectedIndex: selectedIndex,
          onChanged: on,
          tabs: [
            AppTab(
              label: CommonKeys.cancel,
              dirty: dirty,
              child: const Text('first'),
            ),
            const AppTab(label: CommonKeys.confirm, child: Text('second')),
          ],
        ),
      ),
    );
  }

  testWidgets('raw data selectors display currency codes verbatim', (
    tester,
  ) async {
    final changes = <int>[];
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppTabs(
            selectedIndex: 0,
            tabs: const [
              AppTab.rawSelector(label: 'USD'),
              AppTab.rawSelector(label: 'EUR'),
            ],
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('USD'), findsOneWidget);
    await tester.tap(find.text('EUR'));
    await tester.pumpAndSettle();
    expect(changes, [1]);
  });

  testWidgets('initial selectedIndex is honored without onChanged', (
    tester,
  ) async {
    final changes = <int>[];
    await tester.pumpWidget(host(selectedIndex: 1, on: changes.add));
    await tester.pumpAndSettle();

    expect(find.text('second'), findsOneWidget);
    expect(find.text('first'), findsNothing);
    expect(changes, isEmpty);
  });

  testWidgets('selectedIndex moves the tabs without onChanged', (tester) async {
    final changes = <int>[];
    await tester.pumpWidget(host(selectedIndex: 0, on: changes.add));
    await tester.pump();
    changes.clear();

    await tester.pumpWidget(host(selectedIndex: 1, on: changes.add));
    await tester.pumpAndSettle();

    expect(find.text('second'), findsOneWidget);
    expect(changes, isEmpty);
  });

  testWidgets('a user tap still reports the new index', (tester) async {
    final changes = <int>[];
    await tester.pumpWidget(host(selectedIndex: 0, on: changes.add));
    await tester.pump();

    await tester.tap(find.byType(Tab).last);
    await tester.pumpAndSettle();

    expect(changes.last, 1);
  });

  testWidgets('a dirty tab exposes an unsaved-changes label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(dirty: true));

    expect(find.bySemanticsLabel(RegExp('Unsaved changes')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a clean tab has no unsaved-changes label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host());

    expect(find.bySemanticsLabel(RegExp('Unsaved changes')), findsNothing);
    handle.dispose();
  });
}
