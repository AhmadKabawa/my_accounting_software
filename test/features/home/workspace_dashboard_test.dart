import 'dart:async';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_count_chart/app_count_chart.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';
import 'package:accounting_software/app/features/home/presentation/pages/home_screen.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/routing/dashboard_plan.dart';
import 'package:accounting_software/app/routing/route_registry.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/product_line_evidence.dart';

class _Access implements AccessRepository {
  _Access(this.permissions, this.operate, this.multi, this.ar);
  final Set<Permission> permissions;
  final bool operate, multi, ar;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'one',
      username: 'manager',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: permissions,
      branches: [
        AccessBranch(
          id: 1,
          code: 'A',
          name: ar ? 'فرع المدينة' : 'City branch',
          canView: true,
          canOperate: operate,
        ),
        if (multi)
          const AccessBranch(
            id: 2,
            code: 'B',
            name: 'Second branch',
            canView: true,
            canOperate: true,
          ),
      ],
      warehouses: const [
        AccessWarehouse(
          id: 1,
          code: 'W',
          name: 'West',
          type: 'BRANCH',
          branchId: 1,
          isSellable: true,
        ),
        AccessWarehouse(
          id: 2,
          code: 'E',
          name: 'East',
          type: 'BRANCH',
          branchId: 2,
          isSellable: true,
        ),
      ],
      posTerminals: const [
        AccessPosTerminal(
          id: 5,
          code: 'POS',
          name: 'Front',
          branchId: 1,
          isDefault: true,
        ),
      ],
    ),
  );
}

class _Readings implements DashboardRepository {
  final periods = <DashboardPeriod>[];
  final calls = <(Indicator, DashboardScope)>[];
  Indicator? failed;
  bool empty = false;
  Completer<void>? wait;
  @override
  Future<Either<Failure, DashboardValue>> read(
    Indicator id,
    DashboardScope scope,
    DateTime asOf, {
    DashboardPeriod period = DashboardPeriod.today,
  }) async {
    calls.add((id, scope));
    periods.add(period);
    if (wait != null && scope.branch == 1) await wait!.future;
    if (id == failed) return const Left(UnexpectedFailure());
    if (id == Indicator.sales) {
      final window = period.at(asOf);
      final counts = [14, 26, 21, 37, 17, 43, 31];
      return Right(
        DashboardValue.sales(
          window,
          [
            if (!empty)
              for (final (index, day) in window.days.indexed)
                (
                  day: day,
                  count: counts[index % counts.length],
                  amount: scope.showSalesAmounts
                      ? Money.parse('12450.50', 1)
                      : null,
                ),
          ],
          currencies: const {
            1: CurrencyDisplay(currencyId: 1, label: 'USD', decimalPlaces: 2),
          },
        )!,
      );
    }
    return Right(
      DashboardValue(
        empty
            ? 0
            : switch (id) {
                Indicator.shift => 1,
                Indicator.lowStock => 12,
                Indicator.receipts => 23,
                Indicator.supplierPayments => 9,
                Indicator.postedPurchases => 5,
                Indicator.purchases => 8,
                Indicator.inbound => 3,
                _ => 2,
              },
        shiftInvoices: id == Indicator.shift && !empty && scope.showShiftSales
            ? 7
            : null,
      ),
    );
  }
}

Future<AccessCubit> _access({
  Set<Permission> permissions = const {Permission.all},
  bool operate = true,
  bool multi = false,
  bool ar = false,
}) async {
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_Access(permissions, operate, multi, ar)),
  );
  addTearDown(access.close);
  await access.load();
  return access;
}

Widget _home(_Readings data) => HomeScreen(
  registeredRoutes: registeredRoutes,
  planner: buildDashboardPlan,
  repository: () => data,
);

Future<void> _render(
  WidgetTester tester,
  AccessCubit access,
  _Readings data, {
  bool ar = false,
  bool dark = false,
  double scale = 1,
}) async {
  final locale = Locale(ar ? 'ar' : 'en');
  useTranslations(locale);
  await tester.pumpWidget(
    BlocProvider.value(
      value: access,
      child: buildTestApp(
        direction: ar ? TextDirection.rtl : TextDirection.ltr,
        locale: locale,
        textScale: scale,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: productLineRouteEvidenceKey,
          child: Scaffold(body: _home(data)),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(loadProductLineRouteEvidenceFonts);
  testWidgets(
    'cashier POS payment permission does not reveal office vouchers',
    (tester) async {
      final access = await _access(
        permissions: {
          Permissions.pos.session,
          Permissions.finance.payments,
          Permissions.finance.expenses,
          Permissions.inventory.view,
          Permissions.inventory.viewOtherBranches,
          Permissions.parties.view,
          Permissions.parties.quickAdd,
          Permissions.reconcile.cash,
          Permissions.sales.create,
          Permissions.sales.discount,
          Permissions.sales.post,
          Permissions.sales.returnDocument,
          Permissions.sales.view,
        },
      );
      final data = _Readings();
      await _render(tester, access, data);
      await tester.pumpAndSettle();
      expect(find.text(HomeKeys.resume.en), findsOneWidget);
      expect(find.text('Shift invoices 7'), findsOneWidget);
      expect(find.text(HomeKeys.receipt.en), findsNothing);
      expect(
        data.calls.any(
          (call) => call.$1.isDocument || call.$2.showSalesAmounts,
        ),
        isFalse,
      );
      expect(find.text(HomeKeys.documents.en), findsNothing);
      expect(find.text(HomeKeys.payment.en), findsNothing);
      expect(find.text(HomeKeys.journal.en), findsNothing);
      expect(
        data.calls.map((call) => call.$1),
        isNot(contains(Indicator.vouchers)),
      );
    },
  );
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final ar in [true, false]) {
      testWidgets('dashboard at $width Arabic=$ar', (tester) async {
        final dark = width == 360 ? ar : !ar;
        setScreenSize(tester, Size(width, 1000));
        final data = _Readings();
        await _render(
          tester,
          await _access(ar: ar),
          data,
          ar: ar,
          dark: dark,
        );
        await tester.pumpAndSettle();
        expect(
          data.calls.map((entry) => entry.$1),
          unorderedEquals(Indicator.values),
        );
        expect(
          data.calls.every((entry) => entry.$2.warehouses.single == 1),
          isTrue,
        );
        expect(find.byType(AppCountChart), findsNWidgets(2));
        expect(
          find.text(ar ? HomeKeys.resume.ar : HomeKeys.resume.en),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('DASHBOARD_PREVIEW')) {
          await captureProductLineEvidence(tester, 'home-${width.toInt()}-$ar');
        }
      });
    }
  }
  testWidgets('no access, unregistered route and read only branch', (
    tester,
  ) async {
    final data = _Readings();
    await _render(tester, await _access(permissions: {}), data);
    expect(find.text(HomeKeys.noAvailableCardsTitle.en), findsOneWidget);
    expect(data.calls, isEmpty);
    final access = await _access(operate: false);
    final plan = buildDashboardPlan(access, registeredRoutes)!;
    expect(plan.tasks.keys, isNot(contains(Task.receipt)));
    expect(plan.indicators.keys, isNot(contains(Indicator.shift)));
    expect(buildDashboardPlan(access, [])!.indicators, isEmpty);
  });
  testWidgets(
    'error retry is isolated and a confirmed zero has its own state',
    (tester) async {
      final data = _Readings()..failed = Indicator.sales;
      final access = await _access(
        permissions: {Permissions.sales.view, Permissions.purchasing.view},
      );
      setScreenSize(tester, const Size(360, 860));
      await _render(tester, access, data, scale: 1.6);
      await tester.pumpAndSettle();
      expect(find.text(HomeKeys.unavailable.en), findsOneWidget);
      expect(find.text(HomeKeys.purchases.en), findsOneWidget);
      data
        ..failed = null
        ..empty = true;
      await tester.tap(find.byTooltip(CommonKeys.retry.en));
      await tester.pumpAndSettle();
      expect(find.text(HomeKeys.noSales.en), findsOneWidget);
      expect(
        data.calls.where((entry) => entry.$1 == Indicator.purchases),
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'no query before selection, delayed previous branch is discarded',
    (tester) async {
      final data = _Readings()..wait = Completer<void>();
      final access = await _access(
        multi: true,
        permissions: {Permissions.inventory.view},
      );
      await _render(tester, access, data);
      expect(find.text(HomeKeys.chooseBranch.en), findsOneWidget);
      expect(data.calls, isEmpty);
      await access.selectBranch(1);
      await tester.pump();
      expect(find.byType(AppSkeleton), findsWidgets);
      data.empty = true;
      await access.selectBranch(2);
      await tester.pumpAndSettle();
      expect(data.calls.last.$2.warehouses, [2]);
      data.empty = false;
      data.wait!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Second branch'), findsOneWidget);
      expect(find.text('12'), findsNothing);
      expect(find.text('0'), findsNWidgets(2));
    },
  );
  testWidgets(
    'history opens its registered destination and refreshes on return',
    (tester) async {
      useTranslations(const Locale('en'));
      final data = _Readings();
      final access = await _access(permissions: {Permissions.sales.view});
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(body: _home(data)),
          ),
          GoRoute(
            path: SalesRoutes.list.path,
            builder: (_, _) => const Scaffold(body: Text('History page')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider.value(
          value: access,
          child: buildTestApp(router: router, locale: const Locale('en')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(HomeKeys.salesLog.en));
      await tester.pumpAndSettle();
      expect(find.text('History page'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(data.calls, hasLength(2));
    },
  );
  testWidgets(
    'period races keep the latest sales while current tasks stay loaded',
    (tester) async {
      final data = _Readings();
      setScreenSize(tester, const Size(1200, 1000));
      await _render(tester, await _access(ar: true), data, ar: true);
      await tester.pumpAndSettle();
      expect(find.textContaining('12,450.50'), findsOneWidget);
      final delayed = Completer<void>();
      data.wait = delayed;
      await tester.tap(find.text(HomeKeys.week.ar));
      await tester.pump();
      expect(find.textContaining('12,450.50'), findsNothing);
      data.wait = null;
      await tester.tap(find.text(DatePickerKeys.previousMonth.ar));
      await tester.pumpAndSettle();
      expect(find.text(HomeKeys.weeklyTrend.ar), findsOneWidget);
      expect(data.periods.last, DashboardPeriod.previousMonth);
      expect(
        data.calls.where((call) => call.$1 == Indicator.shift),
        hasLength(1),
      );
      expect(
        data.calls.where((call) => call.$1 == Indicator.receipts),
        hasLength(3),
      );
      delayed.complete();
      await tester.pumpAndSettle();
      final chart = tester
          .widgetList<AppCountChart>(find.byType(AppCountChart))
          .singleWhere((c) => !c.horizontal);
      expect(chart.points.length, inInclusiveRange(4, 5));
      expect(find.textContaining('87,153.50'), findsNothing);
      if (const bool.fromEnvironment('DASHBOARD_PREVIEW')) {
        await captureProductLineEvidence(tester, 'home-month-rtl');
      }
      await tester.tap(find.text(HomeKeys.today.ar));
      await tester.pumpAndSettle();
      expect(find.textContaining('12,450.50'), findsOneWidget);
    },
  );

  testWidgets(
    'finance only shows partial counts until failed voucher retries',
    (tester) async {
      final data = _Readings()..failed = Indicator.receipts;
      final access = await _access(
        operate: false,
        permissions: {Permissions.finance.payments, Permissions.finance.view},
      );
      setScreenSize(tester, const Size(360, 1000));
      await _render(tester, access, data, scale: 1.6);
      await tester.pumpAndSettle();
      expect(find.text(HomeKeys.sales.en), findsNothing);
      expect(find.text(HomeKeys.receipt.en), findsNothing);
      expect(find.text('9'), findsOneWidget);
      expect(find.byType(AppCountChart), findsNothing);
      data.failed = null;
      await tester.ensureVisible(find.byTooltip(CommonKeys.retry.en));
      await tester.tap(find.byTooltip(CommonKeys.retry.en));
      await tester.pumpAndSettle();
      expect(find.byType(AppCountChart), findsOneWidget);
      expect(
        data.calls.where((entry) => entry.$1 == Indicator.supplierPayments),
        hasLength(1),
      );
      data.empty = true;
      await tester.tap(find.text(DatePickerKeys.thisMonth.en));
      await tester.pumpAndSettle();
      expect(find.text(HomeKeys.noDocuments.en), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
