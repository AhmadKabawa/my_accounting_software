import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';
import 'package:accounting_software/app/features/reports/domain/reports_repository.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_cubit.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_page.dart';
import '../../helpers/localized_app.dart';

class _Access extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}

class _Repository implements ReportsRepository {
  final queries = <ReportQuery>[];
  Failure? failure;
  bool empty = false;
  @override
  Future<Either<Failure, ReportPageResult>> read(ReportQuery query) async {
    queries.add(query);
    if (failure != null) return Left(failure!);
    return Right(ReportPageResult(
      items: empty ? [] : [
        ReportRow(branchId: query.branchId, branchName: 'Branch A',
          warehouseId: query.isValuation ? 7 : null,
          warehouseName: query.isValuation ? 'Warehouse' : null,
          currencyId: 1, currencyCode: 'USD', net: Money.parse('70.25', 1),
          valuation: Money.parse('40', 1), cashierName: 'Alice', cashierId: 'a',
          incomplete: 0),
      ],
      totalCount: empty ? 0 : 52, currentPage: query.page,
      totalPages: empty ? 1 : 3, incompleteCount: 0,
    ));
  }
}

class _AccessFixture {
  _AccessFixture(Set<Permission> permissions) : grants = permissions {
    when(remote.getMyAccess).thenAnswer((_) async => Right(AccessSnapshot(
      userId: 'u', username: 'test', email: null, isSuperAdmin: false,
      roles: [], permissions: grants,
      branches: const [
        AccessBranch(id: 1, code: 'A', name: 'Branch A', canView: true, canOperate: false),
        AccessBranch(id: 2, code: 'B', name: 'Branch B', canView: true, canOperate: false),
      ],
      warehouses: const [
        AccessWarehouse(id: 7, code: 'W', name: 'Warehouse', type: 'SELLABLE', branchId: 1, isSellable: true),
      ],
      posTerminals: [],
    )));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(remote));
  }

  final _Access remote = _Access();
  Set<Permission> grants;
  late final AccessCubit access;
  Future<void> start() => access.load(preferredBranchId: 1);
}

void main() {
  test('branch, permission, error, unavailable and empty states do not present stale data', () async {
    final fixture = _AccessFixture({ReportScope.read, ReportScope.costs});
    await fixture.start();
    final repo = _Repository();
    final cubit = ReportsCubit(repo, fixture.access, ReportScope(fixture.access.state.snapshot!), 1, FlashMessages());
    await cubit.load();
    expect(cubit.state.result?.totalCount, 52);
    repo.failure = const PermissionFailure();
    await cubit.refresh();
    expect(cubit.state.result, isNull);
    expect(cubit.state.failure?.messageKey, ReportKeys.denied);
    repo.failure = null;
    await cubit.refresh();
    await cubit.setPage(2);
    expect(repo.queries.last.page, 2);
    repo.failure = const NotFoundFailure();
    await cubit.setType(ReportType.profit);
    expect(cubit.state.result, isNull);
    expect(cubit.state.failure?.messageKey, ReportKeys.unavailable);
    repo.failure = const UnexpectedFailure();
    await cubit.setQuery(cubit.state.query.copyWith(page: 1, cashier: 'a'));
    expect(cubit.state.result, isNull);
    expect(cubit.state.failure, isA<UnexpectedFailure>());
    repo.failure = null;
    repo.empty = true;
    await cubit.refresh();
    expect(cubit.state.result?.items, isEmpty);
    await fixture.access.selectBranch(2);
    final count = repo.queries.length;
    expect((await cubit.fetch(cubit.state.query)).isLeft(), isTrue);
    expect(repo.queries.length, count);
    await cubit.close();
    await fixture.access.close();
  });

  testWidgets('denied user makes no RPC and sees denial', (tester) async {
    useTranslations(const Locale('en'));
    final fixture = _AccessFixture({ReportScope.costs});
    await fixture.start();
    await tester.pumpWidget(buildTestApp(home: Scaffold(body: ReportsPage(
      access: fixture.access, createCubit: (_, _) => throw StateError('must not fetch'),
    ))));
    await tester.pumpAndSettle();
    expect(find.text(ReportKeys.denied.en), findsOneWidget);
    expect(find.byType(AppTabs), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await fixture.access.close();
  });

  for (final width in [360.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('D1 report $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 900));
        final locale = direction == TextDirection.rtl ? const Locale('ar') : const Locale('en');
        useTranslations(locale);
        final fixture = _AccessFixture({ReportScope.read, ReportScope.costs});
        await fixture.start();
        final repo = _Repository();
        final settings = _Settings();
        when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
            .thenAnswer((_) async => null);
        sl.registerSingleton<AppSettingsManager>(settings);
        addTearDown(() async {
          await sl.unregister<AppSettingsManager>();
          await fixture.access.close();
        });
        await tester.pumpWidget(buildTestApp(
          home: Scaffold(body: ReportsPage(
            access: fixture.access,
            createCubit: (scope, branch) => ReportsCubit(repo, fixture.access, scope, branch, FlashMessages()),
          )),
          locale: locale, direction: direction, theme: AppTheme.light(),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.widget<AppTabs>(find.byType(AppTabs)).tabs.length, 3);
        tester.widget<AppTabs>(find.byType(AppTabs)).onChanged!(1);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(repo.queries.last.type, ReportType.valuation);
        final count = repo.queries.length;
        await fixture.access.load();
        await tester.pumpAndSettle();
        expect(repo.queries.length, count);
        await fixture.access.selectBranch(2);
        await tester.pumpAndSettle();
        expect(repo.queries.last.branchId, 2);
        fixture.grants = {ReportScope.read};
        await fixture.access.load();
        await tester.pumpAndSettle();
        expect(tester.widget<AppTabs>(find.byType(AppTabs)).tabs.length, 1);
        expect(repo.queries.last.type, ReportType.sales);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
