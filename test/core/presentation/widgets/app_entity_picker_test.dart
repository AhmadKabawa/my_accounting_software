import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('multi picker commits two selected entries only on Done', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    List<int>? committed;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [
              AppEntityOption<int>(value: 1, label: 'Category A'),
              AppEntityOption<int>(value: 2, label: 'Category B'),
              AppEntityOption<int>(value: 3, label: 'Category C'),
            ],
            selectionMode: AppEntitySelectionMode.multi,
            label: 'Categories',
            onChanged: (values) => committed = values,
          ),
        ),
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Category A').first);
    await tester.tap(find.text('Category B').first);
    await tester.pumpAndSettle();

    expect(committed, isNull);
    expect(find.text('2 Selected'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(committed, [1, 2]);
  });

  testWidgets('phone picker always exposes an explicit close action', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'One')],
            label: 'Test picker',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Close'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
  });

  testWidgets('open panel refreshes when server search replaces options', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    var options = const [
      AppEntityOption<int>(value: 1, label: 'Alpha'),
      AppEntityOption<int>(value: 2, label: 'Beta'),
    ];

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: AppEntityPicker<int>(
              options: options,
              label: 'Lookup',
              onChanged: (_) {},
              onSearchChanged: (_) {
                setState(() {
                  options = const [
                    AppEntityOption<int>(value: 3, label: 'Gamma'),
                  ];
                });
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Gamma');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Gamma'),
      ),
      findsOneWidget,
    );
    expect(find.text('Alpha'), findsNothing);
  });
}
