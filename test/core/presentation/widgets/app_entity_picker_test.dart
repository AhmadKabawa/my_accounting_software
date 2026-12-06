import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  testWidgets('tablet overlay uses a compact responsive panel', (tester) async {
    setScreenSize(tester, const Size(900, 1000));

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'One')],
            label: 'Tablet picker',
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

    final panel = find.byKey(const ValueKey<String>('app-entity-picker-panel'));
    expect(panel, findsOneWidget);
    expect(tester.getSize(panel).width, 600);
    expect(tester.getSize(panel).height, lessThanOrEqualTo(600));
  });

  testWidgets('desktop single selection commits and closes the overlay', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    List<int>? selected;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'One')],
            label: 'Desktop picker',
            onChanged: (values) => selected = values,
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

    final panel = find.byKey(const ValueKey<String>('app-entity-picker-panel'));
    expect(panel, findsOneWidget);
    expect(tester.getSize(panel).width, 720);
    expect(tester.getSize(panel).height, lessThanOrEqualTo(648));

    await tester.tap(find.text('One').last);
    await tester.pumpAndSettle();

    expect(selected, [1]);
    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
  });

  testWidgets('desktop overlay keeps the background interactive', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    var backgroundTaps = 0;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: Column(
            children: [
              AppEntityPicker<int>(
                options: const [AppEntityOption<int>(value: 1, label: 'One')],
                label: 'Desktop picker',
                onChanged: (_) {},
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => backgroundTaps++,
                child: const Text('Background action'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is InkWell && widget.child is AnimatedContainer,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsOneWidget,
    );

    await tester.tap(find.text('Background action'));
    await tester.pumpAndSettle();

    expect(backgroundTaps, 1);
    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
  });

  testWidgets(
    'desktop overlay follows scrolling and closes when its field leaves the viewport',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));

      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 600),
                  AppEntityPicker<int>(
                    options: const [
                      AppEntityOption<int>(value: 1, label: 'One'),
                    ],
                    label: 'Scrollable picker',
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 1200),
                ],
              ),
            ),
          ),
        ),
      );

      final field = find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      );
      await tester.tap(field);
      await tester.pumpAndSettle();

      final panel = find.byKey(
        const ValueKey<String>('app-entity-picker-panel'),
      );
      expect(panel, findsOneWidget);
      final initialTop = tester.getTopLeft(panel).dy;

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();

      expect(panel, findsOneWidget);
      expect(tester.getTopLeft(panel).dy, lessThan(initialTop));

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();

      expect(panel, findsNothing);
    },
  );

  testWidgets(
    'desktop panel fits a short viewport when the field starts near the bottom',
    (tester) async {
      setScreenSize(tester, const Size(1366, 500));

      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 420),
                  AppEntityPicker<int>(
                    options: const [
                      AppEntityOption<int>(value: 1, label: 'One'),
                    ],
                    label: 'Short viewport picker',
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 800),
                ],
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

      final panel = find.byKey(
        const ValueKey<String>('app-entity-picker-panel'),
      );
      expect(panel, findsOneWidget);
      final rect = tester.getRect(panel);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(500));
      expect(rect.height, greaterThan(180));
    },
  );

  testWidgets('multi-selection draft survives resize while the panel is open', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [
              AppEntityOption<int>(value: 1, label: 'One'),
              AppEntityOption<int>(value: 2, label: 'Two'),
            ],
            selectionMode: AppEntitySelectionMode.multi,
            label: 'Resizable picker',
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
    await tester.tap(find.text('One').first);
    await tester.pumpAndSettle();
    expect(find.text('1 Selected'), findsOneWidget);

    setScreenSize(tester, const Size(1366, 900));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsOneWidget,
    );
    expect(find.text('1 Selected'), findsOneWidget);
    expect(find.text('One').last, findsOneWidget);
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
      find.descendant(of: find.byType(ListTile), matching: find.text('Gamma')),
      findsOneWidget,
    );
    expect(find.text('Alpha'), findsNothing);
  });
  testWidgets('server query callback owns filtering and sorting', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    String? query;
    Map<String, Set<String>>? filters;
    String? sortId;
    AppEntitySortDirection? direction;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [
              AppEntityOption<int>(value: 1, label: 'Alpha'),
              AppEntityOption<int>(value: 2, label: 'Beta'),
            ],
            label: 'Remote lookup',
            onChanged: (_) {},
            onQueryChanged: (q, f, sort, order) {
              query = q;
              filters = f;
              sortId = sort;
              direction = order;
            },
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
    expect(query, isNull);
    await tester.pump(const Duration(milliseconds: 299));
    expect(query, isNull);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();

    expect(query, 'Gamma');
    expect(filters, isEmpty);
    expect(sortId, isNull);
    expect(direction, AppEntitySortDirection.ascending);
    // Remote results are authoritative; local text filtering is disabled.
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
  });

  test('option exposes its original entity data to filter predicates', () {
    final entity = <String, Object?>{'name': 'Alpha', 'rank': 7};
    final option = AppEntityOption<int>(value: 1, label: 'Alpha', data: entity);

    expect(option.data, same(entity));
  });

  testWidgets('desktop Escape closes the overlay and restores field focus', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'One')],
            label: 'Desktop picker',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    final field = find.descendant(
      of: find.byType(AppEntityPicker<int>),
      matching: find.byType(InkWell),
    );
    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
    final focusNode = tester.widget<InkWell>(field).focusNode!;
    expect(tester.binding.focusManager.primaryFocus, same(focusNode));
  });

  testWidgets('desktop keyboard arrows and Enter select an option', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    List<int>? selected;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [
              AppEntityOption<int>(value: 1, label: 'One'),
              AppEntityOption<int>(value: 2, label: 'Two'),
            ],
            label: 'Desktop picker',
            onChanged: (values) => selected = values,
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

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(selected, [2]);
    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
  });
}
