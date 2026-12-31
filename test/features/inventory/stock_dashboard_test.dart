import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_dashboard.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/inventory/presentation/stock_dashboard_screen.dart';
import 'package:accounting_software/app/features/inventory/presentation/stock_dashboard_cubit.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/product_line_evidence.dart';

class _Access implements AccessRepository {
  _Access(this.permissions);
  final Set<Permission> permissions;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'user',
      username: 'reader',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: permissions,
      posTerminals: const [],
      branches: [
        for (final id in [1, 2])
          AccessBranch(
            id: id,
            code: '$id',
            name: 'Branch $id',
            canView: true,
            canOperate: false,
          ),
      ],
      warehouses: [
        for (final id in [1, 2, 3, 4])
          AccessWarehouse(
            id: id,
            code: '$id',
            name: ['North', 'South', 'Central', 'Damaged'][id - 1],
            type: ['GENERAL', 'SHOP_FLOOR', 'CENTRAL', 'DAMAGED'][id - 1],
            branchId: id == 3
                ? null
                : id == 4
                ? 1
                : id,
            isSellable: id < 3,
          ),
      ],
    ),
  );
}

class _Reader implements StockReader {
  final calls = <(int, List<int>, StockSection, int)>[];
  final metrics = <StockMetric?>[];
  Completer<void>? wait;
  bool fail = false;
  int cancelled = 0;
  @override
  Future<StockReport?> dashboard({
    required int branch,
    required List<int> ids,
    required StockSection section,
    required void Function(void Function()) registerCancel,
    required int days,
    required int offset,
    StockMetric? metric,
  }) async {
    metrics.add(metric);
    calls.add((branch, ids, section, days));
    registerCancel(() {
      cancelled++;
    });
    await wait?.future;
    if (fail) return null;
    return StockReport(
      {
        'scope': ids,
        'branch_id': branch,
        'as_of': '2026-12-30T12:15:00Z',
        'complete': true,
        'total': 1,
        'available': 32,
        'depleted': 2,
        'damaged': 1,
        'low': 1,
        'transit': 1,
        'sites': [
          for (final id in ids)
            <String, dynamic>{
              'warehouse_id': id,
              'available': id == 4 ? 0 : 32,
              'low': id == 4 ? 0 : 1,
              'damaged': id == 4 ? 1 : 0,
              'incoming': id == 4 ? 0 : 1,
              'outgoing': 0,
            },
        ],
        'rows': <DashboardRow>[
          switch (section) {
            StockSection.stock => {
              'warehouse_id': ids.first,
              'product_id': 1,
              'product_name': 'Running shoes',
              'variant_name': 'Blue · 42',
              'sku': 'TR42',
              'min_quantity': '5',
              'quantity_available': '2',
              'unit_name': 'pair',
            },
            StockSection.transfers => {
              'id': 2,
              'transfer_number': 'TR-28',
              'status': 'IN_TRANSIT',
              'origin': 'South',
              'destination': 'North',
              'event_at': '2026-12-29',
            },
            StockSection.drafts => {
              'warehouse_id': ids.first,
              'id': 3,
              'adjustment_number': 'AD-5',
              'status': 'DRAFT',
              'adjustment_date': '2026-12-28',
            },
            StockSection.activity => {
              'warehouse_id': ids.first,
              'movement_type': 'TRANSFER_IN',
              'variant_id': 5,
              'direction': 'IN',
              'product_name': 'Training shirt',
              'sku': 'T5',
              'quantity': '3',
              'unit_name': 'pcs',
              'movement_date': '2026-12-30',
              'reference_id': 2,
            },
          },
        ],
      },
      branch,
      ids,
      section,
    );
  }
}

void main() {
  setUpAll(loadProductLineRouteEvidenceFonts);
  setUp(() => useTranslations(const Locale('en')));
  testWidgets(
    'a branch change cancels all old reads before rendering new stock',
    (tester) async {
      final access = AccessCubit(
        getMyAccess: GetMyAccessUseCase(_Access({InventoryScope.read})),
      );
      addTearDown(access.close);
      await access.load(preferredBranchId: 1);
      final pending = Completer<void>();
      final reader = _Reader()..wait = pending;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: StockDashboard(
              repository: reader,
              access: access,
              uri: Uri.parse('/inventory'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(reader.calls, hasLength(4));
      reader.wait = null;
      await access.selectBranch(2);
      await tester.pumpAndSettle();
      expect(reader.cancelled, 4);
      pending.complete();
      await tester.pumpAndSettle();
      expect(reader.calls.last.$2, [2]);
      expect(find.text('North'), findsNothing);
      expect(find.text('Branch 2'), findsOneWidget);
    },
  );

  testWidgets(
    'transfer-only access and foreign drill-down never start a read',
    (tester) async {
      final reader = _Reader();
      for (final grant in [
        const Permission('inventory.transfer'),
        InventoryScope.read,
      ]) {
        final access = AccessCubit(
          getMyAccess: GetMyAccessUseCase(_Access({grant})),
        );
        addTearDown(access.close);
        await access.load(preferredBranchId: 1);
        await tester.pumpWidget(
          buildTestApp(
            home: Scaffold(
              body: StockDashboard(
                repository: reader,
                access: access,
                uri: Uri.parse(
                  grant == InventoryScope.read
                      ? '/inventory?metric=low&branch=1&warehouse=2'
                      : '/inventory',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(reader.calls, isEmpty);
      }
    },
  );

  testWidgets(
    'each metric requests its scoped page and returns to selected warehouse',
    (tester) async {
      setScreenSize(tester, const Size(1366, 1000));
      final access = AccessCubit(
        getMyAccess: GetMyAccessUseCase(_Access({InventoryScope.read})),
      );
      addTearDown(access.close);
      await access.load(preferredBranchId: 1);
      final reader = _Reader();
      final router = GoRouter(
        initialLocation: '/inventory?warehouse=1',
        routes: [
          GoRoute(
            path: '/inventory',
            builder: (_, state) => Scaffold(
              body: StockDashboard(
                repository: reader,
                access: access,
                uri: state.uri,
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(buildTestApp(router: router));
      await tester.pumpAndSettle();
      for (final metric in StockMetric.values) {
        final target = find.byKey(
          ValueKey<(StockMetric, int?)>((
            metric,
            metric == StockMetric.incoming || metric == StockMetric.outgoing
                ? 1
                : null,
          )),
        );
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(reader.metrics.last, metric);
        expect(reader.calls.last.$2, [1]);
        expect(reader.calls.last.$3, metric.section);
        router.pop();
        await tester.pumpAndSettle();
        expect(target, findsOneWidget);
      }
    },
  );
  test('scope excludes other branches and gates central separately', () async {
    for (final grant in [false, true]) {
      final result = await _Access({
        InventoryScope.read,
        if (grant) const Permission('warehouse.central.access'),
      }).getMyAccess();
      final scope = InventoryScope(
        result.getOrElse(() => throw StateError('access')),
      );
      expect(dashboardSites(scope, 1).map((w) => w.id), [1, if (grant) 3, 4]);
      expect(scope.canSeeCosts, isFalse);
    }
    expect(
      InventoryRoutes.balancesPath(4, product: 9),
      '/inventory/balances?warehouse=4&product=9',
    );
    expect(
      () => StockReport(
        {
          'rows': [],
          'as_of': '2026-12-30',
          'complete': true,
          'branch_id': 1,
          'scope': [2],
        },
        1,
        [1],
        StockSection.activity,
      ),
      throwsFormatException,
    );
  });
  test(
    'local retry, cancelled late reply, movement-only period, empty scope',
    () async {
      final reader = _Reader()..fail = true;
      final c = StockDashboardCubit(reader, 1, [1], null);
      await c.refresh();
      expect(c.state.values, everyElement(isA<Unavailable>()));
      reader.fail = false;
      final pending = Completer<void>();
      reader.wait = pending;
      final old = c.load(StockSection.activity);
      reader.wait = null;
      await c.load(StockSection.activity, period: 30);
      final latest = c.state[StockSection.activity];
      pending.complete();
      await old;
      expect(c.state[StockSection.activity], same(latest));
      expect(latest, isA<Loaded>());
      expect(
        reader.calls.where((v) => v.$3 == StockSection.stock),
        hasLength(1),
      );
      expect(reader.cancelled, greaterThan(0));
      expect(c.lastSuccess(StockSection.activity), isNotNull);
      reader.fail = true;
      await c.load(StockSection.activity);
      expect(c.state[StockSection.activity], isA<Unavailable>());
      expect(c.lastSuccess(StockSection.activity), isNotNull);
      await c.close();
      final empty = StockDashboardCubit(reader, 1, [], null);
      await empty.refresh();
      expect(reader.calls, hasLength(7));
      await empty.close();
    },
  );
  for (final width in [360.0, 600.0, 900.0, 1200.0, 1366.0]) {
    for (final ar in [true, false]) {
      for (final dark in [true, false]) {
        testWidgets('stock $width rtl=$ar dark=$dark', (tester) async {
          setScreenSize(tester, Size(width, 1000));
          final access = AccessCubit(
            getMyAccess: GetMyAccessUseCase(_Access({InventoryScope.read})),
          );
          addTearDown(access.close);
          await access.load(preferredBranchId: 1);
          final reader = _Reader();
          final locale = Locale(ar ? 'ar' : 'en');
          useTranslations(locale);
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: ar ? TextDirection.rtl : TextDirection.ltr,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              debugShowCheckedModeBanner: false,
              textScale: width == 360 && dark ? 1.3 : 1,
              home: RepaintBoundary(
                key: productLineRouteEvidenceKey,
                child: Scaffold(
                  body: StockDashboard(
                    repository: reader,
                    access: access,
                    uri: Uri.parse('/inventory'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(reader.calls, hasLength(4));
          expect(reader.calls.every((v) => v.$2.join(',') == '1,4'), isTrue);
          expect(tester.takeException(), isNull);
          await captureProductLineEvidence(
            tester,
            'inventory-${width.toInt()}-$ar-$dark',
          );
          await access.selectBranch(2);
          await tester.pumpAndSettle();
          expect(reader.calls.last.$2, [2]);
          expect(find.text('North'), findsNothing);
        });
      }
    }
  }
}
