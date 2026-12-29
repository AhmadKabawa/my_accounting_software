import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('button trigger opens the picker and manage discards selection', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    var manages = 0;
    List<int>? committed;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppEntityPicker<int>(
            label: 'Relationship',
            triggerLabelKey: CommonKeys.confirm,
            manageAction: (
              label: CommonKeys.updatedAt,
              onPressed: () {
                manages++;
              },
            ),
            options: const [AppEntityOption(value: 1, label: 'Alpha')],
            selectionMode: AppEntitySelectionMode.multi,
            onChanged: (values) => committed = values,
          ),
        ),
      ),
    );
    expect(find.byTooltip(CommonKeys.updatedAt.en), findsNothing);
    await tester.tap(find.text(CommonKeys.confirm.en));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(CommonKeys.updatedAt.en));
    await tester.pumpAndSettle();
    expect(manages, 1);
    expect(committed, isNull);
    expect(find.byTooltip(CommonKeys.updatedAt.en), findsNothing);
  });

  testWidgets('multi picker select all adds every loaded option', (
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
              AppEntityOption<int>(value: 1, label: 'Alpha'),
              AppEntityOption<int>(value: 2, label: 'Beta'),
            ],
            selectionMode: AppEntitySelectionMode.multi,
            showSelectAll: true,
            onChanged: (values) => committed = values,
          ),
        ),
      ),
    );
    await tester.tap(
      find
          .descendant(
            of: find.byType(AppEntityPicker<int>),
            matching: find.byType(InkWell),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('2 Selected'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(committed, [1, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clear selection tooltip distinguishes selection from search', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'Alpha')],
            selected: const [1],
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(
      find.byTooltip(
        CatalogUiKeys.clearSelection.tr(
          context: tester.element(find.byType(AppEntityPicker<int>)),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('remote search resets once when the picker closes', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    final queries = <String>[];
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'Alpha')],
            label: 'Searchable picker',
            onSearchChanged: queries.add,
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
    await tester.enterText(find.byType(TextField).last, 'brand query');
    await tester.pump(const Duration(milliseconds: 350));
    expect(queries, ['brand query']);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(queries, ['brand query', '']);

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      '',
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(queries, ['brand query', '']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('query reset retains active filters and sort', (tester) async {
    setScreenSize(tester, const Size(900, 900));
    String? query;
    final queries = <String>[];
    Map<String, Set<String>>? receivedFilters;
    String? sortId;
    AppEntitySortDirection? direction;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [
              AppEntityOption<int>(value: 1, label: 'Alpha', code: 'A'),
              AppEntityOption<int>(value: 2, label: 'Beta', code: 'B'),
            ],
            label: 'Remote lookup',
            filters: [
              AppEntityFilter<int>(
                id: 'status',
                label: 'Status',
                values: [
                  AppEntityFilterValue<int>(
                    id: 'active',
                    label: 'Active',
                    matches: (_) => true,
                  ),
                ],
              ),
            ],
            sorts: [
              AppEntitySort<int>(
                id: 'name',
                label: 'Name',
                compare: (a, b) => a.label.compareTo(b.label),
              ),
            ],
            onChanged: (_) {},
            onQueryChanged: (q, filters, sort, order) {
              queries.add(q);
              query = q;
              receivedFilters = filters;
              sortId = sort;
              direction = order;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(Badge));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final filterChip = find.byType(FilterChip).first;
    final filterScrollable = find
        .ancestor(of: filterChip, matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      filterChip,
      80,
      scrollable: filterScrollable,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(filterChip).overlaps(tester.getRect(filterScrollable)),
      isTrue,
    );
    await tester.tap(filterChip);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(filterChip).selected, isTrue);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField).last, 'Alpha');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(query, 'Alpha');
    expect(receivedFilters, {
      'status': {'active'},
    });
    expect(sortId, 'name');
    expect(direction, AppEntitySortDirection.ascending);
    expect(queries.last, 'Alpha');

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(query, isEmpty);
    expect(receivedFilters, {
      'status': {'active'},
    });
    expect(sortId, 'name');
    expect(direction, AppEntitySortDirection.ascending);
    expect(queries.last, isEmpty);
    final resetCountAfterClose = queries.where((value) => value.isEmpty).length;

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(
      queries.where((value) => value.isEmpty).length,
      resetCountAfterClose,
    );
  });

  testWidgets(
    'closing before debounce cancels pending search and sends reset',
    (tester) async {
      setScreenSize(tester, const Size(390, 844));
      final queries = <String>[];
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: const [AppEntityOption<int>(value: 1, label: 'Alpha')],
              label: 'Searchable picker',
              onSearchChanged: queries.add,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'not yet debounced');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      expect(queries, ['']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mouse hover remains safe in a narrow scrollable picker overlay',
    (tester) async {
      setScreenSize(tester, const Size(640, 420));
      final mouse = TestPointer(41, PointerDeviceKind.mouse);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: SingleChildScrollView(
              controller: scrollController,
              child: Column(
                children: [
                  const SizedBox(height: 360),
                  SizedBox(
                    width: 280,
                    child: AppEntityPicker<int>(
                      options: const [
                        AppEntityOption<int>(value: 1, label: 'Alpha'),
                        AppEntityOption<int>(value: 2, label: 'Beta'),
                      ],
                      label: 'Narrow picker',
                      onChanged: (_) {},
                    ),
                  ),
                  const SizedBox(height: 600),
                ],
              ),
            ),
          ),
        ),
      );
      final field = find.byType(InkWell).first;
      final initialCenter = tester.getCenter(field);
      await tester.sendEventToBinding(
        mouse.addPointer(location: initialCenter),
      );
      await tester.sendEventToBinding(mouse.hover(initialCenter));
      await tester.sendEventToBinding(mouse.down(initialCenter));
      await tester.sendEventToBinding(mouse.up());
      await tester.pumpAndSettle();
      final panel = find.byKey(
        const ValueKey<String>('app-entity-picker-panel'),
      );
      expect(panel, findsOneWidget);
      await tester.sendEventToBinding(mouse.hover(tester.getCenter(panel)));
      await tester.sendEventToBinding(
        mouse.hover(tester.getTopLeft(panel) + const Offset(2, 2)),
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.sendEventToBinding(mouse.hover(tester.getCenter(field)));
      await tester.sendEventToBinding(mouse.down(tester.getCenter(field)));
      await tester.sendEventToBinding(mouse.up());
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('app-entity-picker-panel')),
        findsOneWidget,
      );
      await tester.sendEventToBinding(mouse.hover(tester.getCenter(panel)));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('every close route resets a non-empty remote search once', (
    tester,
  ) async {
    Future<void> verifyRoute({
      required Size size,
      required bool multi,
      required Future<void> Function(WidgetTester tester) close,
    }) async {
      setScreenSize(tester, size);
      final queries = <String>[];
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: const [AppEntityOption<int>(value: 1, label: 'Alpha')],
              selectionMode: multi
                  ? AppEntitySelectionMode.multi
                  : AppEntitySelectionMode.single,
              label: 'Route picker',
              onSearchChanged: queries.add,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Alpha');
      await tester.pump(const Duration(milliseconds: 350));
      expect(queries, ['Alpha']);
      await close(tester);
      await tester.pumpAndSettle();
      expect(queries, ['Alpha', '']);

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(queries, ['Alpha', '']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }

    await verifyRoute(
      size: const Size(390, 844),
      multi: false,
      close: (t) async => t.tap(find.byTooltip('Close')),
    );
    await verifyRoute(
      size: const Size(1366, 900),
      multi: false,
      close: (t) async => t.sendKeyEvent(LogicalKeyboardKey.escape),
    );
    await verifyRoute(
      size: const Size(1366, 900),
      multi: false,
      close: (t) async => t.tapAt(const Offset(10, 10)),
    );
    await verifyRoute(
      size: const Size(390, 844),
      multi: false,
      close: (t) async => t.tapAt(const Offset(10, 10)),
    );
    await verifyRoute(
      size: const Size(390, 844),
      multi: false,
      close: (t) async => t.tap(find.text('Alpha').last),
    );
    await verifyRoute(
      size: const Size(390, 844),
      multi: true,
      close: (t) async => t.tap(find.text('Cancel')),
    );
    await verifyRoute(
      size: const Size(390, 844),
      multi: true,
      close: (t) async => t.tap(find.text('Done')),
    );
  });

  testWidgets('scrolling the anchor out of view resets remote search', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    final queries = <String>[];
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              children: [
                const SizedBox(height: 600),
                AppEntityPicker<int>(
                  options: const [
                    AppEntityOption<int>(value: 1, label: 'Alpha'),
                  ],
                  label: 'Scrollable lookup',
                  onSearchChanged: queries.add,
                  onChanged: (_) {},
                ),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Alpha');
    await tester.pump(const Duration(milliseconds: 350));
    expect(queries, ['Alpha']);
    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
    expect(queries, ['Alpha', '']);
    await tester.pump(const Duration(milliseconds: 500));
    expect(queries, ['Alpha', '']);
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('scrolling outside the desktop panel does not close it', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scrollController,
            child: SizedBox(
              height: 1800,
              child: Stack(
                children: [
                  Positioned(
                    top: 320,
                    left: 40,
                    child: SizedBox(
                      width: 300,
                      child: AppEntityPicker<int>(
                        options: const [
                          AppEntityOption<int>(value: 1, label: 'One'),
                        ],
                        label: 'Desktop picker',
                        onChanged: (_) {},
                      ),
                    ),
                  ),
                ],
              ),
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
    final panel = find.byKey(const ValueKey<String>('app-entity-picker-panel'));
    expect(panel, findsOneWidget);

    final gesture = await tester.startGesture(
      const Offset(1200, 800),
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveBy(const Offset(0, -120));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(scrollController.offset, greaterThan(0));
    expect(panel, findsOneWidget);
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

      await tester.dragFrom(const Offset(1200, 450), const Offset(0, -80));
      await tester.pumpAndSettle();

      expect(panel, findsOneWidget);
      expect(tester.getTopLeft(panel).dy, lessThan(initialTop));

      await tester.dragFrom(const Offset(1200, 450), const Offset(0, -1000));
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

  testWidgets(
    'panel rows receive taps and touch gestures away from the screen origin',
    (tester) async {
      const sizes = [Size(390, 844), Size(900, 1000), Size(1366, 900)];

      for (final size in sizes) {
        for (final verticalFactor in [0.35, 0.75]) {
          setScreenSize(tester, size);
          var selectedId = 0;
          var backgroundTaps = 0;
          final fieldTop = size.height * verticalFactor;

          await tester.pumpWidget(
            buildTestApp(
              direction: TextDirection.ltr,
              home: Scaffold(
                body: Stack(
                  children: [
                    Positioned.fill(
                      child: ElevatedButton(
                        onPressed: () => backgroundTaps++,
                        child: const Text('Background action'),
                      ),
                    ),
                    Positioned(
                      top: fieldTop,
                      left: 40,
                      child: SizedBox(
                        width: 300,
                        child: AppEntityPicker<int>(
                          options: const [
                            AppEntityOption<int>(
                              value: 1,
                              label: 'Selectable entity',
                            ),
                          ],
                          label: 'Entity',
                          onChanged: (values) => selectedId = values.first,
                        ),
                      ),
                    ),
                  ],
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
          await tester.tap(find.text('Selectable entity').last);
          await tester.pumpAndSettle();

          expect(
            selectedId,
            1,
            reason: 'tester.tap at $size / $verticalFactor',
          );
          expect(
            backgroundTaps,
            0,
            reason:
                'tester.tap reached the background at $size / $verticalFactor',
          );

          selectedId = 0;
          await tester.tap(field);
          await tester.pumpAndSettle();
          final row = find.text('Selectable entity').last;
          final gesture = await tester.startGesture(
            tester.getCenter(row),
            kind: PointerDeviceKind.touch,
          );
          await gesture.up();
          await tester.pumpAndSettle();

          expect(
            selectedId,
            1,
            reason: 'touch gesture at $size / $verticalFactor',
          );
          expect(
            backgroundTaps,
            0,
            reason:
                'touch gesture reached the background at $size / $verticalFactor',
          );
        }
      }
    },
  );

  testWidgets('panel padding is inside the panel tap region', (tester) async {
    setScreenSize(tester, const Size(1366, 900));
    var backgroundTaps = 0;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: ElevatedButton(
                  onPressed: () => backgroundTaps++,
                  child: const Text('Background action'),
                ),
              ),
              Positioned(
                top: 320,
                left: 80,
                child: SizedBox(
                  width: 300,
                  child: AppEntityPicker<int>(
                    options: const [
                      AppEntityOption<int>(value: 1, label: 'Entity'),
                    ],
                    label: 'Picker',
                    onChanged: (_) {},
                  ),
                ),
              ),
            ],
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
    final rect = tester.getRect(panel);
    await tester.tapAt(Offset(rect.left + 8, rect.center.dy));
    await tester.pumpAndSettle();

    expect(panel, findsOneWidget);
    expect(backgroundTaps, 0);
  });

  testWidgets(
    'quick-add dialog taps keep tablet and desktop panels open until selection',
    (tester) async {
      for (final size in [const Size(900, 1000), const Size(1366, 900)]) {
        setScreenSize(tester, size);
        List<int>? selected;

        await tester.pumpWidget(
          buildTestApp(
            direction: TextDirection.ltr,
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('Background action'),
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: 300,
                      child: AppEntityPicker<int>(
                        options: const [
                          AppEntityOption<int>(value: 1, label: 'Existing'),
                        ],
                        label: 'Picker',
                        quickAdd: AppEntityQuickAdd<int>(
                          label: 'Add entity',
                          onAdd: (context, _) => showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Quick add'),
                              content: TextButton(
                                onPressed: () {},
                                child: const Text('Dialog action'),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(
                                    context,
                                    const AppEntityOption<int>(
                                      value: 2,
                                      label: 'Created entity',
                                    ),
                                  ),
                                  child: const Text('Save entity'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        onChanged: (values) => selected = values,
                      ),
                    ),
                  ),
                ],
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
        await tester.tap(find.byTooltip('Add entity'));
        await tester.pumpAndSettle();

        expect(panel, findsOneWidget);
        await tester.tap(find.text('Dialog action'));
        await tester.pumpAndSettle();
        expect(panel, findsOneWidget);

        await tester.tap(find.text('Save entity'));
        await tester.pumpAndSettle();
        expect(selected, [2]);
        expect(panel, findsNothing);
      }
    },
  );
  testWidgets(
    'tablet and desktop search and pointer events are safe in RTL and LTR',
    (tester) async {
      for (final size in [
        const Size(390, 844),
        const Size(900, 1000),
        const Size(1366, 900),
      ]) {
        for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
          setScreenSize(tester, size);
          List<int>? selected;
          await tester.pumpWidget(
            buildTestApp(
              direction: direction,
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.only(top: 260),
                  child: AppEntityPicker<int>(
                    options: const [
                      AppEntityOption<int>(value: 1, label: 'Alpha'),
                      AppEntityOption<int>(value: 2, label: 'Beta'),
                    ],
                    label: 'Picker',
                    onChanged: (values) => selected = values,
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
          await tester.enterText(find.byType(TextField).last, 'Beta');
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(find.text('Beta').last, findsOneWidget);
          await tester.tap(find.text('Beta').last);
          await tester.pumpAndSettle();
          expect(selected, [2]);
          expect(tester.takeException(), isNull);

          await tester.tap(field);
          await tester.pumpAndSettle();
          final panel = find.byKey(
            const ValueKey<String>('app-entity-picker-panel'),
          );
          expect(panel, findsOneWidget);
          await tester.tapAt(const Offset(12, 12));
          await tester.pumpAndSettle();
          expect(panel, findsNothing);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('quick add cancellation is inert and multi add preserves draft', (
    tester,
  ) async {
    setScreenSize(tester, const Size(900, 1000));
    List<int>? selected;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'Existing')],
            selectionMode: AppEntitySelectionMode.multi,
            selected: const [1],
            quickAdd: AppEntityQuickAdd<int>(
              label: 'Add entity',
              onAdd: (context, name) async =>
                  AppEntityOption<int>(value: 2, label: name),
            ),
            onChanged: (values) => selected = values,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Created');
    await tester.pumpAndSettle();
    final addCreatedLabel = find.text('Add entity: Created');
    final addCreatedRow = find.ancestor(
      of: addCreatedLabel,
      matching: find.byType(ListTile),
    );
    final panelRect = tester.getRect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
    );
    final rowRect = tester.getRect(addCreatedRow);
    final listView = find.descendant(
      of: find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      matching: find.byType(ListView),
    );
    final hitTestResult = tester.hitTestOnBinding(
      tester.getCenter(addCreatedRow),
    );
    final addRowRenderObject = tester.renderObject(addCreatedRow);

    expect(addCreatedRow, findsOneWidget);
    expect(
      rowRect.left >= panelRect.left &&
          rowRect.right <= panelRect.right &&
          rowRect.top >= panelRect.top &&
          rowRect.bottom <= panelRect.bottom,
      isTrue,
      reason: 'Quick-add row must be fully inside the picker panel.',
    );
    expect(listView, findsOneWidget);
    expect(
      tester.getSize(listView).height,
      greaterThan(tester.getSize(addCreatedRow).height),
      reason: 'The list viewport must be taller than the quick-add row.',
    );
    expect(
      hitTestResult.path.any(
        (entry) => identical(entry.target, addRowRenderObject),
      ),
      isTrue,
      reason: 'The quick-add row must be present in the center hit-test path.',
    );

    await tester.tap(addCreatedLabel);
    await tester.pumpAndSettle();
    expect(find.text('Add entity: Created'), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'Another');
    await tester.pumpAndSettle();
    expect(find.text('Add entity: Another'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(selected, [1, 2]);
  });

  testWidgets(
    'quick-add row stays pinned and hit-testable across responsive layouts',
    (tester) async {
      for (final size in [
        const Size(390, 844),
        const Size(900, 1000),
        const Size(1366, 900),
      ]) {
        for (final multi in [false, true]) {
          for (final query in ['No matching result', 'Item']) {
            setScreenSize(tester, size);
            List<int>? selected;
            await tester.pumpWidget(
              buildTestApp(
                direction: TextDirection.ltr,
                home: Scaffold(
                  body: AppEntityPicker<int>(
                    options: const [
                      AppEntityOption<int>(value: 1, label: 'Item Alpha'),
                      AppEntityOption<int>(value: 2, label: 'Item Beta'),
                    ],
                    selected: multi ? const [1] : const [],
                    selectionMode: multi
                        ? AppEntitySelectionMode.multi
                        : AppEntitySelectionMode.single,
                    quickAdd: AppEntityQuickAdd<int>(
                      label: 'Add entity',
                      onAdd: (_, name) async => null,
                    ),
                    onChanged: (values) => selected = values,
                  ),
                ),
              ),
            );
            await tester.tap(find.byType(InkWell).first);
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField).last, query);
            await tester.pumpAndSettle();

            final rowLabel = find.text('Add entity: $query');
            final row = find.ancestor(
              of: rowLabel,
              matching: find.byType(ListTile),
            );
            final panelFinder = find.byKey(
              const ValueKey<String>('app-entity-picker-panel'),
            );
            final list = find.descendant(
              of: panelFinder,
              matching: find.byType(ListView),
            );
            expect(row, findsOneWidget);
            expect(list, findsOneWidget);
            expect(
              tester.getSize(row).height,
              lessThanOrEqualTo(
                AppComponentSize.medium.of(tester.element(row)),
              ),
              reason:
                  'The pinned quick-add row must honor the medium size token.',
            );
            expect(
              tester.getSize(list).height,
              greaterThanOrEqualTo(tester.getSize(row).height),
              reason:
                  'The responsive panel must reserve a usable list viewport.',
            );
            final hit = tester.hitTestOnBinding(tester.getCenter(row));
            final rowRenderObject = tester.renderObject(row);
            expect(
              hit.path.any((entry) => identical(entry.target, rowRenderObject)),
              isTrue,
            );
            if (multi) {
              expect(find.text('Done'), findsOneWidget);
              expect(
                tester
                    .hitTestOnBinding(tester.getCenter(find.text('Done')))
                    .path,
                isNotEmpty,
              );
              await tester.tap(find.text('Done'));
              await tester.pumpAndSettle();
              expect(
                find.byKey(const ValueKey<String>('app-entity-picker-panel')),
                findsNothing,
              );
              expect(
                selected,
                isNull,
                reason:
                    'Confirming an unchanged draft must not emit a selection.',
              );
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          }
        }
      }
    },
  );

  testWidgets(
    'short tablet keeps filters and multi-selection scrollable with a usable quick-add list',
    (tester) async {
      setScreenSize(tester, const Size(900, 600));
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.5)),
              child: Scaffold(
                body: AppEntityPicker<int>(
                  options: const [
                    AppEntityOption<int>(value: 1, label: 'Item Alpha'),
                    AppEntityOption<int>(value: 2, label: 'Item Beta'),
                    AppEntityOption<int>(value: 3, label: 'Item Gamma'),
                  ],
                  selected: const [1, 2, 3],
                  selectionMode: AppEntitySelectionMode.multi,
                  filters: [
                    for (var filterIndex = 0; filterIndex < 3; filterIndex++)
                      AppEntityFilter<int>(
                        id: 'filter-$filterIndex',
                        label: 'Filter group $filterIndex',
                        values: [
                          for (var valueIndex = 0; valueIndex < 6; valueIndex++)
                            AppEntityFilterValue<int>(
                              id: 'value-$valueIndex',
                              label: 'Choice $valueIndex with a longer label',
                              matches: (_) => true,
                            ),
                        ],
                      ),
                  ],
                  quickAdd: AppEntityQuickAdd<int>(
                    label: 'Add entity',
                    onAdd: (_, name) async => null,
                  ),
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(Badge));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final filterChip = find.byType(FilterChip).first;
      final filterScrollable = find
          .ancestor(of: filterChip, matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(
        filterChip,
        80,
        scrollable: filterScrollable,
      );
      // The filter list is nested in the panel's clipped viewport. Ensure the
      // chip is brought into view through every enclosing viewport, not merely
      // into the nearest scrollable's bounds.
      await tester.ensureVisible(filterChip);
      await tester.pumpAndSettle();
      final chipRect = tester.getRect(filterChip);
      final viewportRect = tester.getRect(filterScrollable);
      expect(
        viewportRect.contains(chipRect.center),
        isTrue,
        reason: 'The filter chip center must be inside its scroll viewport.',
      );
      await tester.tap(filterChip);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(filterChip).selected, isTrue);
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byType(TextField).last, 'New item');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final panel = find.byKey(
        const ValueKey<String>('app-entity-picker-panel'),
      );
      final list = find.descendant(of: panel, matching: find.byType(ListView));
      final addRow = find.ancestor(
        of: find.text('Add entity: New item'),
        matching: find.byType(ListTile),
      );
      expect(addRow, findsOneWidget);
      expect(list, findsOneWidget);
      expect(
        tester.getSize(list).height,
        greaterThanOrEqualTo(44),
        reason: 'The list viewport must remain usable on a short tablet.',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'multi picker without filters gives the results list all remaining body space',
    (tester) async {
      setScreenSize(tester, const Size(900, 600));
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: const [
                AppEntityOption<int>(value: 1, label: 'Existing Alpha'),
                AppEntityOption<int>(value: 2, label: 'Existing Beta'),
              ],
              selected: const [1, 2],
              selectionMode: AppEntitySelectionMode.multi,
              quickAdd: AppEntityQuickAdd<int>(
                label: 'Add entity',
                onAdd: (_, name) async => null,
              ),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'New item');
      await tester.pumpAndSettle();

      final panel = find.byKey(
        const ValueKey<String>('app-entity-picker-panel'),
      );
      final list = find.descendant(of: panel, matching: find.byType(ListView));
      final addRow = find.ancestor(
        of: find.text('Add entity: New item'),
        matching: find.byType(ListTile),
      );
      final body = find.ancestor(of: list, matching: find.byType(Column)).first;
      expect(list, findsOneWidget);
      expect(addRow, findsOneWidget);
      expect(
        tester.getSize(list).height,
        closeTo(
          tester.getSize(body).height - tester.getSize(addRow).height,
          0.1,
        ),
        reason:
            'Without filters, the list must consume the full body space left after quick-add.',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'quick-add row remains single and pinned while a long result list scrolls',
    (tester) async {
      setScreenSize(tester, const Size(900, 1000));
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: [
                for (var index = 0; index < 30; index++)
                  AppEntityOption<int>(value: index, label: 'Item $index'),
              ],
              quickAdd: AppEntityQuickAdd<int>(
                label: 'Add entity',
                onAdd: (_, name) async => null,
              ),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Item');
      await tester.pumpAndSettle();

      final rowLabel = find.text('Add entity: Item');
      final row = find.ancestor(of: rowLabel, matching: find.byType(ListTile));
      final list = find.descendant(
        of: find.byKey(const ValueKey<String>('app-entity-picker-panel')),
        matching: find.byType(ListView),
      );
      expect(row, findsOneWidget);
      final initialRect = tester.getRect(row);

      await tester.drag(list, const Offset(0, -1200));
      await tester.pumpAndSettle();

      expect(rowLabel, findsOneWidget);
      expect(row, findsOneWidget);
      expect(tester.getRect(row).top, initialRect.top);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cancelled quick add does not change selection', (tester) async {
    setScreenSize(tester, const Size(900, 1000));
    List<int>? selected;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [AppEntityOption<int>(value: 1, label: 'Existing')],
            quickAdd: AppEntityQuickAdd<int>(
              label: 'Add entity',
              onAdd: (context, name) async => null,
            ),
            onChanged: (values) => selected = values,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Cancelled');
    await tester.pumpAndSettle();
    final cancelAddRow = find.ancestor(
      of: find.text('Add entity: Cancelled'),
      matching: find.byType(ListTile),
    );
    await tester.ensureVisible(find.text('Add entity: Cancelled'));
    await tester.pumpAndSettle();
    await tester.tap(cancelAddRow);
    await tester.pumpAndSettle();

    expect(selected, isNull);
    expect(find.byTooltip('Add entity'), findsOneWidget);
  });
  testWidgets('quick add toolbar action is permission gated and responsive', (
    tester,
  ) async {
    final sizes = [
      const Size(390, 844),
      const Size(800, 1000),
      const Size(1280, 900),
    ];
    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      for (final size in sizes) {
        setScreenSize(tester, size);
        List<int>? selected;
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: AppEntityPicker<int>(
                options: const [],
                loadError: 'Load failed',
                quickAdd: AppEntityQuickAdd<int>(
                  label: 'Add brand',
                  onAdd: (context, name) async =>
                      const AppEntityOption<int>(value: 42, label: 'Created'),
                ),
                canQuickAdd: true,
                onChanged: (values) => selected = values,
              ),
            ),
          ),
        );

        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();
        final addButton = find.byTooltip('Add brand');
        expect(addButton, findsOneWidget);
        expect(find.bySemanticsLabel('Add brand'), findsOneWidget);
        await tester.tap(addButton);
        await tester.pumpAndSettle();
        expect(selected, [42]);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('quick add toolbar action is hidden without manage permission', (
    tester,
  ) async {
    setScreenSize(tester, const Size(900, 1000));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [],
            loadError: 'Load failed',
            quickAdd: AppEntityQuickAdd<int>(
              label: 'Add brand',
              onAdd: (context, name) async =>
                  const AppEntityOption<int>(value: 42, label: 'Created'),
            ),
            canQuickAdd: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add brand'), findsNothing);
  });

  testWidgets('mobile editor back closes editor before the picker', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    List<int>? selected;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [],
            quickAdd: AppEntityQuickAdd<int>(
              label: 'Add entity',
              onAdd: (context, name) async {
                final id = await showAppFormDialog<int>(
                  context,
                  (formContext) => AppFormDialog(
                    titleKey: CommonKeys.success,
                    saveLabelKey: CommonKeys.save,
                    cancelLabelKey: CommonKeys.cancel,
                    onSave: () async => Navigator.of(formContext).pop(42),
                    child: const Text('Full editor'),
                  ),
                );
                if (id == null) return null;
                return AppEntityOption<int>(value: id, label: 'Created');
              },
            ),
            canQuickAdd: true,
            onChanged: (values) => selected = values,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add entity'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFormDialog), findsOneWidget);
    expect(find.text('Full editor'), findsOneWidget);
    await tester.tap(find.text('Full editor'));
    await tester.pump();
    expect(find.byTooltip('Add entity'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AppFormDialog), findsNothing);
    expect(find.byTooltip('Add entity'), findsOneWidget);
    expect(selected, isNull);

    await tester.tap(find.byTooltip('Add entity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CommonKeys.save.en));
    await tester.pumpAndSettle();
    expect(selected, [42]);
    expect(find.byTooltip('Add entity'), findsNothing);
  });

  testWidgets('overlay follows nested outer scrollable and closes offscreen', (
    tester,
  ) async {
    setScreenSize(tester, const Size(900, 1000));
    final outerController = ScrollController();
    final innerController = ScrollController();
    addTearDown(outerController.dispose);
    addTearDown(innerController.dispose);
    List<int>? selected;

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: outerController,
            child: SizedBox(
              height: 1600,
              child: Padding(
                padding: const EdgeInsets.only(top: 200),
                child: SizedBox(
                  height: 700,
                  child: SingleChildScrollView(
                    controller: innerController,
                    child: SizedBox(
                      height: 1000,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 300),
                        child: AppEntityPicker<int>(
                          options: const [
                            AppEntityOption<int>(value: 1, label: 'Alpha'),
                          ],
                          label: 'Nested picker',
                          onChanged: (values) => selected = values,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    final panel = find.byKey(const ValueKey<String>('app-entity-picker-panel'));
    final field = find.byType(AppEntityPicker<int>);
    final panelBefore = tester.getTopLeft(panel);
    final fieldBefore = tester.getTopLeft(field);
    outerController.jumpTo(100);
    await tester.pumpAndSettle();

    final panelAfter = tester.getTopLeft(panel);
    final fieldAfter = tester.getTopLeft(field);
    expect(fieldAfter.dy, lessThan(fieldBefore.dy));
    expect(panelAfter.dy, lessThan(panelBefore.dy));
    expect(
      panelAfter.dy - fieldAfter.dy,
      closeTo(panelBefore.dy - fieldBefore.dy, 1),
    );

    outerController.jumpTo(700);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(selected, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
    testWidgets('renders leading and trailing option slots in $direction', (
      tester,
    ) async {
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          direction: direction,
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: [
                AppEntityOption<int>(
                  value: 1,
                  label: 'Slot item',
                  leading: const Icon(Icons.star, key: ValueKey('leading')),
                  trailing: const Icon(Icons.check, key: ValueKey('trailing')),
                ),
              ],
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
      expect(find.byKey(const ValueKey('leading')), findsOneWidget);
      expect(find.byKey(const ValueKey('trailing')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders leading and trailing slots in selected values ($direction)',
      (tester) async {
        setScreenSize(tester, const Size(390, 844));
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: Column(
                children: [
                  AppEntityPicker<int>(
                    options: [
                      AppEntityOption<int>(
                        value: 1,
                        label: 'Single slot',
                        leading: const Icon(
                          Icons.star,
                          key: ValueKey('single-leading'),
                        ),
                        trailing: const Icon(
                          Icons.check,
                          key: ValueKey('single-trailing'),
                        ),
                      ),
                    ],
                    selected: const [1],
                    onChanged: (_) {},
                  ),
                  AppEntityPicker<int>(
                    options: [
                      AppEntityOption<int>(
                        value: 2,
                        label: 'Multi slot',
                        leading: const Icon(
                          Icons.star,
                          key: ValueKey('multi-leading'),
                        ),
                        trailing: const Icon(
                          Icons.check,
                          key: ValueKey('multi-trailing'),
                        ),
                      ),
                    ],
                    selectionMode: AppEntitySelectionMode.multi,
                    selected: const [2],
                    onChanged: (_) {},
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.byKey(const ValueKey('single-leading')), findsOneWidget);
        expect(find.byKey(const ValueKey('single-trailing')), findsOneWidget);
        expect(find.byKey(const ValueKey('multi-leading')), findsOneWidget);
        expect(find.byKey(const ValueKey('multi-trailing')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'disables the quick-add row when the quick-add contract is disabled',
    (tester) async {
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: const [],
              quickAdd: AppEntityQuickAdd<int>(
                label: 'Add item',
                enabled: false,
                onAdd: (_, name) async =>
                    AppEntityOption<int>(value: 9, label: name),
              ),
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
      await tester.enterText(find.byType(TextField), 'New item');
      await tester.pumpAndSettle();

      expect(find.text('Add item: New item'), findsOneWidget);
      final addRow = tester.widget<ListTile>(
        find.ancestor(
          of: find.text('Add item: New item'),
          matching: find.byType(ListTile),
        ),
      );
      expect(addRow.enabled, isFalse);
      final addButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Add item'),
          matching: find.byType(IconButton),
        ),
      );
      expect(addButton.onPressed, isNull);
    },
  );

  testWidgets(
    'quick-created option is not duplicated after it arrives in options',
    (tester) async {
      setScreenSize(tester, const Size(390, 844));
      var options = const <AppEntityOption<int>>[
        AppEntityOption<int>(value: 1, label: 'Existing'),
      ];
      var selected = <int>[];
      await tester.pumpWidget(
        buildTestApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: AppEntityPicker<int>(
                options: options,
                selected: selected,
                quickAdd: AppEntityQuickAdd<int>(
                  label: 'Add entity',
                  onAdd: (_, name) async =>
                      AppEntityOption<int>(value: 2, label: name),
                ),
                canQuickAdd: true,
                onChanged: (values) => setState(() {
                  selected = values;
                  if (values.contains(2)) {
                    options = const [
                      AppEntityOption<int>(value: 1, label: 'Existing'),
                      AppEntityOption<int>(value: 2, label: 'Created'),
                    ];
                  }
                }),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Created');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add entity: Created'));
      await tester.pumpAndSettle();
      expect(selected, [2]);

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Created');
      await tester.pumpAndSettle();

      expect(find.text('Add entity: Created'), findsNothing);
      expect(find.text('Created'), findsWidgets);
    },
  );

  testWidgets(
    'changing the picker key clears an extra option from the prior kind',
    (tester) async {
      setScreenSize(tester, const Size(390, 844));
      var kind = 'brand';
      var options = const <AppEntityOption<int>>[
        AppEntityOption<int>(value: 1, label: 'Existing'),
      ];
      var selected = <int>[];
      late StateSetter updatePicker;
      await tester.pumpWidget(
        buildTestApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              updatePicker = setState;
              return Scaffold(
                body: AppEntityPicker<int>(
                  key: ValueKey(kind),
                  options: options,
                  selected: selected,
                  quickAdd: AppEntityQuickAdd<int>(
                    label: 'Add entity',
                    onAdd: (_, name) async =>
                        AppEntityOption<int>(value: 2, label: name),
                  ),
                  canQuickAdd: true,
                  onChanged: (values) => setState(() {
                    selected = values;
                    if (values.contains(2)) {
                      options = const [
                        AppEntityOption<int>(value: 1, label: 'Existing'),
                        AppEntityOption<int>(value: 2, label: 'Created'),
                      ];
                    }
                  }),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Created');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add entity: Created'));
      await tester.pumpAndSettle();
      expect(selected, [2]);

      updatePicker(() {
        kind = 'gender';
        options = const [];
        selected = [];
      });
      await tester.pumpAndSettle();

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Created');
      await tester.pumpAndSettle();

      expect(find.text('Add entity: Created'), findsOneWidget);
    },
  );

  group('custom leading content (color / image / logo)', () {
    Future<void> openPicker(WidgetTester tester) async {
      // With a selected value the field also hosts the clear button's
      // InkWell, so target the field's own InkWell (the first one).
      await tester.tap(
        find
            .descendant(
              of: find.byType(AppEntityPicker<int>),
              matching: find.byType(InkWell),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('multi panel selected chips render the option leading', (
      tester,
    ) async {
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: const [
                AppEntityOption<int>(
                  value: 1,
                  label: 'Red',
                  leading: ColoredBox(
                    key: ValueKey('swatch'),
                    color: Colors.red,
                  ),
                ),
              ],
              selectionMode: AppEntitySelectionMode.multi,
              selected: const [1],
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await openPicker(tester);

      expect(
        find.descendant(
          of: find.byType(InputChip),
          matching: find.byKey(const ValueKey('swatch')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('optionLeadingSize and valueLeadingSize size the leading', (
      tester,
    ) async {
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: AppEntityPicker<int>(
              options: const [
                AppEntityOption<int>(
                  value: 1,
                  label: 'Logo item',
                  leading: ColoredBox(
                    key: ValueKey('logo'),
                    color: Colors.blue,
                  ),
                ),
              ],
              selected: const [1],
              optionLeadingSize: 40,
              valueLeadingSize: 28,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      final logo = find.byKey(const ValueKey('logo'));
      expect(tester.getSize(logo.first), const Size.square(28));

      await openPicker(tester);
      final rowLogo = find.descendant(
        of: find.byType(ListTile),
        matching: logo,
      );
      expect(tester.getSize(rowLogo), const Size.square(40));
      expect(tester.takeException(), isNull);
    });

    testWidgets('optionContentBuilder replaces row content and keeps tap', (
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
              optionContentBuilder: (context, option, isSelected) =>
                  Text('custom ${option.label} $isSelected'),
              onChanged: (values) => selected = values,
            ),
          ),
        ),
      );
      await openPicker(tester);

      expect(find.text('custom One false'), findsOneWidget);
      await tester.tap(find.text('custom One false'));
      await tester.pumpAndSettle();
      expect(selected, [1]);
      expect(tester.takeException(), isNull);
    });
  });
}
