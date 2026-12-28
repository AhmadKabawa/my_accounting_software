import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_text_styles.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/org/di/org_di.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/branch_detail_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/branch_editor.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_go_routes.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/pages/branch_warehouses_page.dart';

import '../../helpers/localized_app.dart';

const _branch = Branch(id: 1, code: 'B1', name: 'Test branch', isActive: true);
const _damaged = Warehouse(
  id: 10,
  branchId: 1,
  code: 'D',
  name: 'Test damaged warehouse',
  type: WarehouseType.damaged,
  isSellable: false,
  isOnlineFulfillment: false,
  isActive: true,
  address: 'Sample warehouse address',
);
const _central = Warehouse(
  id: 20,
  code: 'C',
  name: 'Test central warehouse',
  type: WarehouseType.central,
  isSellable: true,
  isOnlineFulfillment: true,
  isActive: true,
);

PaginatedResult<T> _page<T>(List<T> items) => PaginatedResult(
  items: items,
  totalCount: items.length,
  currentPage: 1,
  totalPages: 1,
);

class _Access extends Mock implements AccessRepository {}

class _Settings extends Mock implements AppSettingsManager {}

class _Repository implements OrgRepository {
  final branchReads = <int?>[];
  final scopes = <int?>[];
  int writes = 0;
  int damagedCount = 1;
  bool countFails = false;
  Completer<Either<Failure, PaginatedResult<Branch>>>? nextBranches;

  @override
  Future<Either<Failure, PaginatedResult<Branch>>> branches(
    OrgQuery query, {
    int? branchId,
  }) async {
    branchReads.add(branchId);
    final pending = nextBranches;
    nextBranches = null;
    return pending == null ? Right(_page([_branch])) : pending.future;
  }

  @override
  Future<Either<Failure, PaginatedResult<Warehouse>>> warehouses(
    OrgQuery query, {
    required int? branchId,
  }) async {
    scopes.add(branchId);
    return Right(_page([branchId == null ? _central : _damaged]));
  }

  @override
  Future<Either<Failure, Branch>> createBranch(BranchDraft draft) async {
    writes++;
    return const Right(_branch);
  }

  @override
  Future<Either<Failure, Branch>> updateBranch(int id, BranchDraft draft) =>
      createBranch(draft);

  @override
  Future<Either<Failure, Warehouse>> createWarehouse(
    WarehouseDraft draft,
  ) async {
    writes++;
    return Right(draft.branchId == null ? _central : _damaged);
  }

  @override
  Future<Either<Failure, Warehouse>> updateWarehouse(
    int id,
    WarehouseDraft draft,
  ) => createWarehouse(draft);

  @override
  Future<Either<Failure, Unit>> branchActive(int id, bool active) async {
    writes++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> warehouseActive(int id, bool active) =>
      branchActive(id, active);

  @override
  Future<Either<Failure, int>> activeDamagedCount(int branchId) async =>
      countFails ? const Left(NetworkFailure()) : Right(damagedCount);

  @override
  Future<Either<Failure, int>> warehouseCount({
    required int? branchId,
    WarehouseType? type,
    bool? active,
  }) async {
    if (countFails) return const Left(NetworkFailure());
    final row = branchId == null ? _central : _damaged;
    return Right(
      (active == null || active == row.isActive) &&
              (type == null || type == row.type)
          ? 1
          : 0,
    );
  }
}

void main() {
  late _Repository repository;
  late _Access accessRepo;
  late AccessCubit access;
  late FlashMessages flashes;

  Future<void> grants({
    bool write = false,
    bool central = false,
    bool operate = true,
    bool hasBranch = true,
  }) async {
    when(accessRepo.getMyAccess).thenAnswer(
      (_) async => Right(
        AccessSnapshot(
          userId: 'user',
          username: 'user',
          email: null,
          isSuperAdmin: false,
          roles: [],
          permissions: {
            if (write) Permissions.organization.manage,
            if (central) Permissions.warehouse.centralAccess,
          },
          branches: [
            if (hasBranch)
              AccessBranch(
                id: 1,
                code: 'B1',
                name: 'Test branch',
                canView: true,
                canOperate: operate,
              ),
          ],
          warehouses: const [],
          posTerminals: const [],
        ),
      ),
    );
    await access.load();
  }

  GoRouter router(String path) {
    final result = GoRouter(
      initialLocation: path,
      routes: [
        ShellRoute(
          builder: (_, _, child) => Scaffold(body: child),
          routes: buildOrgGoRoutes(accessCubit: access),
        ),
      ],
    );
    addTearDown(result.dispose);
    return result;
  }

  setUp(() async {
    repository = _Repository();
    accessRepo = _Access();
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
    flashes = FlashMessages();
    final settings = _Settings();
    when(
      () => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')),
    ).thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);
    sl.registerSingleton<AccessCubit>(access);
    sl.registerSingleton<FlashMessages>(flashes);
    initOrgDI(
      newPosRequest: () => 'test-org-pos-request',
      posCashboxes: (_, _, _) async => const Left(PermissionFailure()),
    );
    await sl.unregister<OrgRepository>();
    sl.registerSingleton<OrgRepository>(repository);
    await grants();
  });

  tearDown(() async {
    await access.close();
    await sl.reset();
  });

  test('failed access snapshot forbids reads and writes', () async {
    when(
      accessRepo.getMyAccess,
    ).thenAnswer((_) async => const Left(NetworkFailure()));
    await access.load();
    final branches = sl<BranchesCubit>();
    addTearDown(branches.close);
    expect((await branches.fetch(const OrgQuery())).isLeft(), isTrue);
    expect(
      (await branches.save(
        const BranchDraft(code: 'B', name: 'Branch'),
      )).isLeft(),
      isTrue,
    );
    expect(repository.branchReads, isEmpty);
    expect(repository.writes, 0);
  });

  test(
    'write and branch scope are enforced on mutations and central fetch',
    () async {
      final branches = sl<BranchesCubit>();
      final warehouses = sl<WarehouseListCubit>(param1: _branch);
      final central = sl<CentralWarehousesCubit>();
      addTearDown(branches.close);
      addTearDown(warehouses.close);
      addTearDown(central.close);
      expect((await branches.toggle(_branch)).isLeft(), isTrue);
      expect((await warehouses.toggle(_damaged)).isLeft(), isTrue);
      expect((await central.fetch(const OrgQuery())).isLeft(), isTrue);
      expect(repository.writes, 0);
      expect(repository.scopes, isEmpty);

      await grants(write: true, central: true);
      expect((await warehouses.toggle(_central)).isLeft(), isTrue);
      expect((await central.toggle(_damaged)).isLeft(), isTrue);
      await warehouses.fetch(
        const OrgQuery(warehouseType: WarehouseType.damaged),
      );
      await central.fetch(const OrgQuery());
      expect(repository.scopes, [1, null]);
      expect(repository.writes, 0);
    },
  );

  test(
    'last damaged warning uses the exact server count and fails conservatively',
    () async {
      await grants(write: true);
      final warehouses = sl<WarehouseListCubit>(param1: _branch);
      addTearDown(warehouses.close);
      expect(await warehouses.risksDamagedReceipt(_damaged), isTrue);
      repository.damagedCount = 2;
      expect(await warehouses.risksDamagedReceipt(_damaged), isFalse);
      repository.countFails = true;
      expect(await warehouses.risksDamagedReceipt(_damaged), isTrue);
      await warehouses.counts.load();
      expect(warehouses.counts.state!.values, everyElement(isNull));
    },
  );

  test(
    'detail ignores a superseded response and denies an inaccessible branch',
    () async {
      final detail = sl<BranchDetailCubit>(param1: 1);
      final inaccessible = sl<BranchDetailCubit>(param1: 2);
      addTearDown(detail.close);
      addTearDown(inaccessible.close);
      final pending = Completer<Either<Failure, PaginatedResult<Branch>>>();
      repository.nextBranches = pending;
      final older = detail.load();
      await detail.load();
      pending.complete(const Left(NetworkFailure()));
      await older;
      expect(detail.state, isA<BranchDetailReady>());
      await inaccessible.load();
      expect(
        (inaccessible.state as BranchDetailError).failure,
        isA<PermissionFailure>(),
      );
      expect(repository.branchReads, [1, 1]);
    },
  );

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('org routes $width $direction $brightness', (tester) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          await grants(central: true);
          final routes = router('/organization/branches-warehouses');
          await tester.pumpWidget(
            buildTestApp(
              router: routes,
              locale: locale,
              direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark()
                  : AppTheme.light(),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            routes.routeInformationProvider.value.uri.path,
            '/org/branches',
          );
          expect(find.text(_branch.name), findsWidgets);
          final add = locale.languageCode == 'ar'
              ? OrgKeys.addBranch.ar
              : OrgKeys.addBranch.en;
          expect(find.text(add), findsNothing);

          for (final (path, visible) in [
            ('/org/branches/1', _branch.name),
            ('/org/branches/1/warehouses', _damaged.name),
            ('/org/warehouses/central', _central.name),
          ]) {
            routes.go(path);
            await tester.pumpAndSettle();
            expect(find.text(visible), findsWidgets);
            if (path.endsWith('/warehouses')) {
              expect(find.text(_damaged.address!), findsWidgets);
            }
            expect(tester.takeException(), isNull);
          }
          expect(repository.scopes, [1, null]);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }

  testWidgets(
    'central and inaccessible branch deep links make no data request',
    (tester) async {
      useTranslations(const Locale('en'));
      final routes = router('/org/warehouses/central');
      await tester.pumpWidget(
        buildTestApp(router: routes, locale: const Locale('en')),
      );
      await tester.pumpAndSettle();
      routes.go('/org/branches/2/warehouses');
      await tester.pumpAndSettle();
      expect(repository.branchReads, isEmpty);
      expect(repository.scopes, isEmpty);
    },
  );

  testWidgets('central is independent of any available branch', (tester) async {
    useTranslations(const Locale('en'));
    await grants(central: true, hasBranch: false);
    final policy = OrgAccess(access);
    expect(policy.hasStandaloneDestination('/org/warehouses/central'), isTrue);
    expect(policy.hasStandaloneDestination('/home'), isFalse);
    final routes = router('/org/warehouses/central');
    await tester.pumpWidget(
      buildTestApp(router: routes, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text(_central.name), findsWidgets);
    expect(repository.scopes, [null]);
    await grants(hasBranch: false);
    await tester.pumpAndSettle();
    expect(policy.hasStandaloneDestination('/org/warehouses/central'), isFalse);
    expect(policy.hasStandaloneDestination('/org/branches'), isFalse);
    expect(find.text(_central.name), findsNothing);
    expect(repository.scopes, [null]);
  });

  testWidgets(
    'branch editor can be opened by touch and closed cleanly with Escape',
    (tester) async {
      setScreenSize(tester, const Size(360, 900));
      useTranslations(const Locale('en'));
      await grants(write: true);
      final routes = router('/org/branches');
      await tester.pumpWidget(
        buildTestApp(router: routes, locale: const Locale('en')),
      );
      await tester.pumpAndSettle();
      final add = find.text(OrgKeys.addBranch.en).first;
      final target = find
          .ancestor(of: add, matching: find.byType(AppButton))
          .first;
      expect(
        tester.getSize(target).height,
        greaterThanOrEqualTo(
          AppComponentSize.hitArea.of(tester.element(target)),
        ),
      );
      await tester.tap(add.hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(BranchEditor), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<BranchEditor>(),
        isNotNull,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(BranchEditor), findsNothing);
      expect(repository.writes, 0);
    },
  );

  testWidgets(
    'branch creation offers warehouse setup without opening a second dialog',
    (tester) async {
      useTranslations(const Locale('en'));
      await grants(write: true);
      final routes = router('/org/branches');
      await tester.pumpWidget(
        buildTestApp(router: routes, locale: const Locale('en')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(OrgKeys.addBranch.en).first);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(BranchEditor),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), 'B1');
      await tester.enterText(fields.at(1), 'Test branch');
      await tester.tap(find.text(CommonKeys.save.en));
      await tester.pumpAndSettle();
      expect(find.byType(BranchEditor), findsNothing);
      expect(routes.routeInformationProvider.value.uri.path, '/org/branches');
      expect(repository.writes, 1);
      final setup = find.text(OrgKeys.createDamagedTitle.en);
      await tester.ensureVisible(setup);
      await tester.tap(setup);
      await tester.pumpAndSettle();
      expect(find.byType(BranchWarehousesPage), findsOneWidget);
      expect(setup, findsOneWidget);
      expect(repository.writes, 1);
    },
  );

  testWidgets('org.manage cannot override a branch marked view only', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    await grants(write: true, operate: false);
    final routes = router('/org/branches/1/warehouses');
    await tester.pumpWidget(
      buildTestApp(router: routes, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text(_damaged.name), findsWidgets);
    expect(find.text(OrgKeys.addWarehouse.en), findsNothing);
    final warehouses = sl<WarehouseListCubit>(param1: _branch);
    await tester.runAsync(() async {
      expect((await warehouses.toggle(_damaged)).isLeft(), isTrue);
      await warehouses.close();
    });
    expect(repository.writes, 0);
  });

  if (const bool.fromEnvironment('ORG_REVIEW_CAPTURES')) {
    testWidgets('capture Org review frames from rendered fixtures', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final sans = FontLoader(AppFontFamily.sans);
        for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
          sans.addFont(
            rootBundle.load(
              'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
            ),
          );
        }
        await sans.load();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      await grants(write: true, central: true);
      final frame = GlobalKey();
      for (final (name, path, width, rtl, dark) in [
        ('branches-360-rtl-dark', '/org/branches', 360.0, true, true),
        ('details-1200-ltr-light', '/org/branches/1', 1200.0, false, false),
        (
          'warehouses-1200-ltr-light',
          '/org/branches/1/warehouses',
          1200.0,
          false,
          false,
        ),
        (
          'central-900-rtl-light',
          '/org/warehouses/central',
          900.0,
          true,
          false,
        ),
      ]) {
        setScreenSize(tester, Size(width, 900));
        final locale = Locale(rtl ? 'ar' : 'en');
        useTranslations(locale);
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: buildTestApp(
              router: router(path),
              locale: locale,
              direction: rtl ? TextDirection.rtl : TextDirection.ltr,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          try {
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            final file = File('docs/design/reviews/org-redesign/$name.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(png!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
