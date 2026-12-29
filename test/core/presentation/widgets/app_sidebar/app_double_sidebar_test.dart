import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';

import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/keys/shell_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_double_sidebar.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/shell/destinations.dart';

const _items = [
  NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
  NavBarItem.icons(
    icon: AppIcons.catalog,
    label: NavKeys.catalog,
    children: [
      NavBarChild(
        label: BrandsKeys.title,
        icon: AppIcons.brands,
        path: '/catalog/brands',
        group: CatalogHubKeys.groupProductDefinition,
      ),
      NavBarChild(
        label: SeasonsKeys.title,
        icon: AppIcons.seasons,
        path: '/catalog/seasons',
        group: CatalogHubKeys.groupClassification,
      ),
    ],
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  int activeIndex = 1,
  String? activePath,
  bool collapsed = false,
  bool overlay = false,
  VoidCallback? onToggle,
  ValueChanged<int>? onIndex,
  ValueChanged<int>? onDoubleTap,
  ValueChanged<String>? onChild,
  Set<String> closed = const {},
  ValueChanged<Set<String>>? onClosed,
  Widget? body,
  Set<int> marked = const {},
  bool labels = false,
  List<NavBarItem> items = _items,
}) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    buildTestApp(
      home: Scaffold(
        body: AppDoubleSidebar(
          items: items,
          activeIndex: activeIndex,
          onIndexChanged: onIndex ?? (_) {},
          onDoubleTap: onDoubleTap,
          activePath: activePath,
          onChildSelected: onChild,
          collapsed: collapsed,
          overlay: overlay,
          onToggle: onToggle,
          initialClosedGroups: closed,
          onClosedGroupsChanged: onClosed,
          markedIndexes: marked,
          showRailLabels: labels,
          body: body ?? const Text('page body'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('shows the rail, the panel and the page body', (tester) async {
    await _pump(tester);
    expect(find.byTooltip('home'), findsOneWidget);
    expect(find.byTooltip('Catalog'), findsOneWidget);
    expect(find.text('Brands'), findsOneWidget);
    expect(find.text('Seasons'), findsOneWidget);
    expect(find.text('page body'), findsOneWidget);
  });

  testWidgets('every child sits under the heading of its group', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text(CatalogHubKeys.groupProductDefinition.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.groupClassification.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.groupProperties.en), findsNothing);
  });

  testWidgets('a module without sub-pages has no panel', (tester) async {
    await _pump(tester, activeIndex: 0);
    expect(find.text('Brands'), findsNothing);
    expect(find.text(ShellKeys.overview.en), findsNothing);
    expect(find.text('page body'), findsOneWidget);
  });

  testWidgets('collapsed hides the panel but keeps the rail', (tester) async {
    await _pump(tester, collapsed: true);
    expect(find.text('Brands'), findsNothing);
    expect(find.byTooltip('Catalog'), findsOneWidget);
    expect(find.text('page body'), findsOneWidget);
  });

  testWidgets('a rail icon reports its index', (tester) async {
    final taps = <int>[];
    await _pump(tester, onIndex: taps.add);
    await tester.tap(find.byTooltip('home'));
    expect(taps, [0]);
  });

  testWidgets('a single tap on a module with a panel reports its index', (
    tester,
  ) async {
    final taps = <int>[];
    await _pump(tester, onIndex: taps.add);

    await tester.tap(find.byTooltip('Catalog'));
    await tester.pumpAndSettle();

    expect(taps, [1]);
  });

  testWidgets('single tap resolves after the double-tap window', (
    tester,
  ) async {
    final taps = <int>[];
    final doubleTaps = <int>[];
    await _pump(tester, onIndex: taps.add, onDoubleTap: doubleTaps.add);

    await tester.tap(find.byTooltip('Catalog'));
    // The recognizer must keep the first tap pending in case a second tap
    // arrives. pumpAndSettle alone does not advance this timer.
    expect(taps, isEmpty);
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));

    expect(taps, [1]);
    expect(doubleTaps, isEmpty);
  });

  testWidgets('double-tapping a module invokes its Overview action', (
    tester,
  ) async {
    final doubleTaps = <int>[];
    await _pump(tester, onDoubleTap: doubleTaps.add);

    final catalog = find.byTooltip('Catalog');
    await tester.tap(catalog);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(catalog);
    await tester.pumpAndSettle();

    expect(doubleTaps, [1]);
  });

  testWidgets('the Overview row reports the active module', (tester) async {
    final taps = <int>[];
    await _pump(tester, onIndex: taps.add);
    await tester.tap(find.text(ShellKeys.overview.en));
    expect(taps, [1]);
  });

  testWidgets('a child reports its path', (tester) async {
    String? opened;
    await _pump(tester, onChild: (path) => opened = path);
    await tester.tap(find.text('Seasons'));
    expect(opened, '/catalog/seasons');
  });

  testWidgets('the fold button shows only when the owner allows folding', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.byTooltip(ShellKeys.collapseSidebar.en), findsNothing);

    var toggles = 0;
    await _pump(tester, onToggle: () => toggles++);
    await tester.tap(find.byTooltip(ShellKeys.collapseSidebar.en));
    expect(toggles, 1);

    await _pump(tester, collapsed: true, onToggle: () {});
    expect(find.byTooltip(ShellKeys.expandSidebar.en), findsOneWidget);
  });

  testWidgets('no fold button on a module without a panel', (tester) async {
    await _pump(tester, activeIndex: 0, onToggle: () {});
    expect(find.byTooltip(ShellKeys.collapseSidebar.en), findsNothing);
    expect(find.byTooltip(ShellKeys.expandSidebar.en), findsNothing);
  });

  group('headings', () {
    testWidgets('fold on their own and report the folded set', (tester) async {
      Set<String>? reported;
      await _pump(tester, onClosed: (closed) => reported = closed);
      await tester.tap(find.text(CatalogHubKeys.groupProductDefinition.en));
      await tester.pumpAndSettle();
      expect(find.text('Brands'), findsNothing);
      expect(find.text('Seasons'), findsOneWidget);
      expect(reported, {
        'nav.catalog/${CatalogHubKeys.groupProductDefinition.key}',
      });

      await tester.tap(find.text(CatalogHubKeys.groupProductDefinition.en));
      await tester.pumpAndSettle();
      expect(find.text('Brands'), findsOneWidget);
      expect(reported, <String>{});
    });

    testWidgets('start folded when restored as folded', (tester) async {
      await _pump(
        tester,
        closed: {'nav.catalog/${CatalogHubKeys.groupClassification.key}'},
      );
      expect(find.text('Seasons'), findsNothing);
      expect(find.text('Brands'), findsOneWidget);
    });

    testWidgets('the heading holding the active page is never left folded', (
      tester,
    ) async {
      await _pump(
        tester,
        activePath: '/catalog/seasons',
        closed: {'nav.catalog/${CatalogHubKeys.groupClassification.key}'},
      );
      expect(find.text('Seasons'), findsOneWidget);
    });
  });

  group('overlay (tablet)', () {
    testWidgets('floats over the page with a scrim and closes on tap', (
      tester,
    ) async {
      var toggles = 0;
      await _pump(tester, overlay: true, onToggle: () => toggles++);
      expect(find.text('Brands'), findsOneWidget);
      expect(find.text('page body'), findsOneWidget);

      // The panel is on the start side (right in RTL); the left is scrim.
      await tester.tapAt(const Offset(50, 450));
      expect(toggles, 1);
    });

    testWidgets('folded: only the rail and the page', (tester) async {
      await _pump(tester, overlay: true, collapsed: true, onToggle: () {});
      expect(find.text('Brands'), findsNothing);
      expect(find.text('page body'), findsOneWidget);
    });

    testWidgets('Esc closes it', (tester) async {
      var toggles = 0;
      await _pump(tester, overlay: true, onToggle: () => toggles++);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      expect(toggles, 1);
    });
  });

  group('marks', () {
    testWidgets('only the marked module icons get a dot', (tester) async {
      await _pump(tester, marked: const {1});
      expect(
        find.byKey(const ValueKey('appDoubleSidebar.mark.nav.catalog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('appDoubleSidebar.mark.nav.home')),
        findsNothing,
      );
    });
  });

  group('rail labels', () {
    testWidgets('a name under each icon only when asked', (tester) async {
      await _pump(tester, collapsed: true);
      expect(find.text('Catalog'), findsNothing);

      await _pump(tester, collapsed: true, labels: true);
      expect(find.text('Catalog'), findsOneWidget);
      expect(find.text('home'), findsOneWidget);
    });
  });

  group('long lists', () {
    testWidgets('the panel scrolls to the page shown', (tester) async {
      final items = [for (final d in appDestinations) d.item];
      // A reference page is shown under the master data overview.
      await _pump(
        tester,
        items: items,
        activeIndex: 4,
        activePath: '/catalog/age-groups',
      );
      final row = find.text(NavKeys.masterData.en);
      expect(row, findsOneWidget);
      // Visible inside the 900px window, not hidden below the fold.
      expect(tester.getRect(row).bottom, lessThanOrEqualTo(900));
    });
  });
}
