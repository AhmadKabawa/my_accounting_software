import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/keys/shell_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon_data.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_double_sidebar.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/shell/app_shell.dart';
import 'package:accounting_software/app/shell/destinations.dart';

import '../helpers/localized_app.dart';

class _Repository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: const {Permission('sales.view')},
      branches: const [
        AccessBranch(
          id: 1,
          code: 'MAIN',
          name: 'Main',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

class _MemoryStorage implements StorageService {
  final Map<StorageKey, Object> values = {};

  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key] = value as Object;
  }

  @override
  Future<T?> read<T>(StorageKey key) async => values[key] as T?;

  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key);
  }

  @override
  Future<void> clearAll() async => values.clear();

  @override
  Future<bool> containsKey(StorageKey key) async => values.containsKey(key);
}

Future<void> _pump(
  WidgetTester tester,
  AppSettingsManager settings, {
  Size size = const Size(1600, 900),
  String initialLocation = '/first',
  bool secondHasChild = false,
  bool grouped = false,
  UnsavedChangesGuard? guard,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(_Repository()));
  await access.load();
  addTearDown(access.close);

  final destinations = [
    AppDestination(
      item: NavBarItem(icon: Icons.looks_one_outlined, label: NavKeys.home),
      branchIndex: 0,
    ),
    AppDestination(
      item: NavBarItem(
        icon: Icons.looks_two_outlined,
        label: NavKeys.home,
        children: secondHasChild
            ? [
                NavBarChild(
                  label: ShellKeys.more,
                  icon: MaterialIconData(Icons.circle_outlined),
                  path: '/second/child',
                  group: grouped ? NavKeys.person : null,
                ),
              ]
            : const [],
      ),
      branchIndex: 1,
    ),
  ];
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(
          navigationShell: shell,
          destinations: destinations,
          supportsCollapsibleSidebar: true,
          settingsManager: settings,
          unsavedChangesGuard: guard,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/first',
                builder: (_, _) => const Text('First'),
                routes: [
                  GoRoute(
                    path: 'detail',
                    builder: (_, _) => const Text('Detail'),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pos/sale',
                builder: (_, _) => const Text('Cashier'),
              ),
              GoRoute(
                path: '/second',
                builder: (_, _) => const Text('Second'),
                routes: [
                  GoRoute(
                    path: 'child',
                    builder: (_, _) => const Text('Child'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider.value(
      value: access,
      child: buildTestApp(router: router, theme: AppTheme.light()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  bool collapsed(WidgetTester tester) =>
      tester.widget<AppDoubleSidebar>(find.byType(AppDoubleSidebar)).collapsed;

  // Rail icons: both destinations are labelled "home", so the tooltip is
  // found by index (0 = first, 1 = second).
  Finder railIcon(int index) => find.byTooltip('home').at(index);

  Finder childRow() => find.descendant(
    of: find.byType(AppDoubleSidebar),
    matching: find.text(ShellKeys.more.en),
  );

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

  // InkWell resolves onTap only after the double-tap window closes when
  // onDoubleTap is also registered. Advance that clock explicitly; pumpAndSettle
  // alone does not advance pending gesture timers.
  Future<void> tapSingle(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
  }

  group('the panel of a module with sub-pages', () {
    testWidgets('cashier folds temporarily without changing desktop settings', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await settings.setSidebarCollapsed(false);
      await _pump(
        tester,
        settings,
        initialLocation: '/second',
        secondHasChild: true,
      );
      final router = GoRouter.of(tester.element(find.text('Second')));
      router.go('/pos/sale');
      await settle(tester);
      expect(collapsed(tester), isTrue);
      await tester.tap(find.byTooltip(ShellKeys.expandSidebar.en));
      await settle(tester);
      expect(collapsed(tester), isFalse);
      await tester.tap(find.byTooltip(ShellKeys.collapseSidebar.en));
      await settle(tester);
      expect(collapsed(tester), isTrue);
      expect(await settings.getSidebarCollapsedOrNull(), isFalse);
      router.go('/second');
      await settle(tester);
      expect(collapsed(tester), isFalse);
    });

    testWidgets('folds with the rail button and restores its preference', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/second',
        secondHasChild: true,
      );
      expect(collapsed(tester), isFalse);
      expect(childRow(), findsOneWidget);

      await tester.tap(find.byTooltip(ShellKeys.collapseSidebar.en));
      await settle(tester);
      expect(collapsed(tester), isTrue);
      expect(childRow(), findsNothing);
      expect(await settings.getSidebarCollapsedOrNull(), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await _pump(
        tester,
        settings,
        initialLocation: '/second',
        secondHasChild: true,
      );
      expect(collapsed(tester), isTrue);
      expect(find.byTooltip(ShellKeys.expandSidebar.en), findsOneWidget);
    });

    testWidgets('a module without sub-pages has no panel and no fold button', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(tester, settings, secondHasChild: true);
      expect(find.text('First'), findsOneWidget);
      expect(find.byTooltip(ShellKeys.collapseSidebar.en), findsNothing);
      expect(find.byTooltip(ShellKeys.expandSidebar.en), findsNothing);
    });

    testWidgets('the Overview row opens the module page', (tester) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/second/child',
        secondHasChild: true,
      );
      expect(find.text('Child'), findsOneWidget);

      await tester.tap(find.text(ShellKeys.overview.en));
      await settle(tester);
      expect(find.text('Second'), findsOneWidget);
      expect(find.text('Child'), findsNothing);
    });

    testWidgets('a heading folds on its own and the choice is saved', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/second',
        secondHasChild: true,
        grouped: true,
      );
      expect(childRow(), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AppDoubleSidebar),
          matching: find.text(NavKeys.person.en),
        ),
      );
      await settle(tester);
      expect(childRow(), findsNothing);
      expect(await settings.getSidebarClosedGroups(), {'nav.home/nav.person'});

      await tester.pumpWidget(const SizedBox.shrink());
      await _pump(
        tester,
        settings,
        initialLocation: '/second',
        secondHasChild: true,
        grouped: true,
      );
      // Restored folded (the shown page is the module root, not a child).
      expect(childRow(), findsNothing);
    });

    testWidgets('open sections are still saved and restored', (tester) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await settings.setSidebarOpenSections({'nav.home'});
      expect(await settings.getSidebarOpenSections(), {'nav.home'});
      await _pump(tester, settings);
      expect(tester.takeException(), isNull);
    });
  });

  group('tapping the page already shown (desktop)', () {
    testWidgets(
      'a single tap on the selected module folds and unfolds its panel',
      (tester) async {
        final settings = AppSettingsManager(storage: _MemoryStorage());
        await _pump(
          tester,
          settings,
          initialLocation: '/second',
          secondHasChild: true,
        );

        await tapSingle(tester, railIcon(1));
        expect(collapsed(tester), isTrue);
        expect(find.text('Second'), findsOneWidget);

        await tapSingle(tester, railIcon(1));
        expect(collapsed(tester), isFalse);
        expect(find.text('Second'), findsOneWidget);
      },
    );

    testWidgets('double-tapping the module icon opens its Overview', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/second/child',
        secondHasChild: true,
      );
      await tester.tap(railIcon(1));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(railIcon(1));
      await settle(tester);
      expect(find.text('Second'), findsOneWidget);
      expect(find.text('Child'), findsNothing);
    });

    testWidgets('the active page in the panel folds it without navigating', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/second/child',
        secondHasChild: true,
      );
      await tester.tap(childRow());
      await settle(tester);
      expect(collapsed(tester), isTrue);
      expect(find.text('Child'), findsOneWidget);
      expect(await settings.getSidebarCollapsedOrNull(), isTrue);
    });

    testWidgets('a module without sub-pages: the same tap does nothing', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(tester, settings, secondHasChild: true);
      await tester.tap(railIcon(0));
      await settle(tester);
      expect(find.text('First'), findsOneWidget);
      expect(await settings.getSidebarCollapsedOrNull(), isNull);
    });

    testWidgets('another module opens its panel without navigation', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await settings.setSidebarCollapsed(true);
      await _pump(tester, settings, secondHasChild: true);
      expect(find.text('First'), findsOneWidget);

      await tapSingle(tester, railIcon(1));
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsNothing);
      expect(collapsed(tester), isFalse);
      expect(childRow(), findsOneWidget);
    });

    testWidgets('Overview navigates to the selected panel module root', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/first',
        secondHasChild: true,
      );

      await tapSingle(tester, railIcon(1));
      expect(find.text('First'), findsOneWidget);
      await tester.tap(find.text(ShellKeys.overview.en));
      await settle(tester);

      expect(find.text('Second'), findsOneWidget);
      expect(find.text('First'), findsNothing);
      expect(find.text('Child'), findsNothing);
    });

    testWidgets('double-tapping another module navigates to its Overview', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/first',
        secondHasChild: true,
      );

      await tester.tap(railIcon(1));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(railIcon(1));
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Second'), findsOneWidget);
      expect(find.text('First'), findsNothing);
      expect(find.text('Child'), findsNothing);
    });
  });

  group('tablet', () {
    const tablet = Size(800, 900);

    testWidgets('the panel starts folded and is not read from storage', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await settings.setSidebarCollapsed(false);
      await _pump(
        tester,
        settings,
        size: tablet,
        initialLocation: '/second',
        secondHasChild: true,
      );
      expect(collapsed(tester), isTrue);
      expect(
        tester.widget<AppDoubleSidebar>(find.byType(AppDoubleSidebar)).overlay,
        isTrue,
      );
    });

    testWidgets('opens from the rail button, closes on the scrim, unsaved', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        size: tablet,
        initialLocation: '/second',
        secondHasChild: true,
      );
      await tester.tap(find.byTooltip(ShellKeys.expandSidebar.en));
      await settle(tester);
      expect(collapsed(tester), isFalse);
      expect(childRow(), findsOneWidget);

      await tester.tapAt(const Offset(50, 450));
      await settle(tester);
      expect(collapsed(tester), isTrue);
      expect(await settings.getSidebarCollapsedOrNull(), isNull);
    });

    testWidgets('choosing a page closes the floating panel', (tester) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        size: tablet,
        initialLocation: '/second',
        secondHasChild: true,
      );
      await tester.tap(find.byTooltip(ShellKeys.expandSidebar.en));
      await settle(tester);

      await tester.tap(childRow());
      await settle(tester);
      expect(find.text('Child'), findsOneWidget);
      expect(collapsed(tester), isTrue);
    });
  });

  group('narrow desktop', () {
    const laptop = Size(1366, 768);

    testWidgets('starts with the panel folded when nothing is saved', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        size: laptop,
        initialLocation: '/second',
        secondHasChild: true,
      );
      expect(collapsed(tester), isTrue);
      // A default is not a choice: nothing is saved.
      expect(await settings.getSidebarCollapsedOrNull(), isNull);
    });

    testWidgets('a saved choice wins over the width', (tester) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await settings.setSidebarCollapsed(false);
      await _pump(
        tester,
        settings,
        size: laptop,
        initialLocation: '/second',
        secondHasChild: true,
      );
      expect(collapsed(tester), isFalse);
    });

    testWidgets('a wide desktop keeps the panel open', (tester) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(
        tester,
        settings,
        initialLocation: '/second',
        secondHasChild: true,
      );
      expect(collapsed(tester), isFalse);
    });
  });

  group('module names under the rail icons', () {
    testWidgets('off by default, switched by the rail button and saved', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      await _pump(tester, settings);
      expect(
        tester
            .widget<AppDoubleSidebar>(find.byType(AppDoubleSidebar))
            .showRailLabels,
        isFalse,
      );

      await tester.tap(find.byTooltip(ShellKeys.showRailLabels.en));
      await settle(tester);
      expect(
        tester
            .widget<AppDoubleSidebar>(find.byType(AppDoubleSidebar))
            .showRailLabels,
        isTrue,
      );
      expect(await settings.getSidebarRailLabels(), isTrue);
      expect(find.byTooltip(ShellKeys.hideRailLabels.en), findsOneWidget);
    });
  });

  group('unsaved changes', () {
    Finder mark() =>
        find.byKey(const ValueKey('appDoubleSidebar.mark.nav.home'));

    testWidgets('a dot appears on the module whose branch is dirty', (
      tester,
    ) async {
      final settings = AppSettingsManager(storage: _MemoryStorage());
      final guard = UnsavedChangesGuard();
      await _pump(tester, settings, guard: guard);
      expect(mark(), findsNothing);

      guard.updateForm(
        key: 'form',
        branchIndex: 1,
        dirty: true,
        confirm: () async => true,
        discard: () {},
      );
      await settle(tester);
      expect(mark(), findsOneWidget);

      guard.unregister('form');
      await settle(tester);
      expect(mark(), findsNothing);
    });
  });
}
