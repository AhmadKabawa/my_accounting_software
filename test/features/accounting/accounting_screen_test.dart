import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_models.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_repository.dart';
import 'package:accounting_software/app/features/accounting/presentation/accounting_cubit.dart';
import 'package:accounting_software/app/features/accounting/presentation/accounting_screen.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/accounting_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_matrix.dart';
import 'account_tree_test.dart' show account;

class TestAccess implements AccessRepository {
  TestAccess(this.permissions);
  final Set<Permission> permissions;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(userId: 'test', username: 'test', email: null,
      isSuperAdmin: false, roles: const [], permissions: permissions,
      branches: const [], warehouses: const [], posTerminals: const []),
  );
}

class TestLedger implements AccountingRepository {
  bool fail = false;
  @override
  Future<Either<Failure, AccountingSnapshot>> load() async => fail
      ? const Left(ServerFailure())
      : Right(AccountingSnapshot(
          accounts: [account(1), account(2, parent: 1, postable: true)],
          mappings: const [], balances: const {}, baseCurrency: null,
        ));

  @override
  Future<Either<Failure, GlAccount>> save(AccountDraft draft, {GlAccount? original}) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, AccountMapping>> upsert(AccountMapping mapping) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping) =>
      throw UnimplementedError();
}

Future<AccessCubit> accessFor(Permission permission) async {
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(TestAccess({permission})));
  await access.load();
  return access;
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        for (final mapping in [false, true]) {
          testWidgets('ACC-01 $width $direction dark=$dark mapping=$mapping', (tester) async {
            final rtl = direction == TextDirection.rtl;
            useTranslations(Locale(rtl ? 'ar' : 'en'));
            final access = await accessFor(const Permission('accounting.view'));
            addTearDown(access.close);
            await pumpScreenMatrix(tester,
              home: BlocProvider.value(
                value: access,
                child: Scaffold(body: AccountingScreen(
                  mapping: mapping, query: const {},
                  createCubit: () => AccountingCubit(TestLedger(), access),
                )),
              ),
              width: width,
              direction: direction,
              dark: dark,
            );
            expect(find.text(rtl ? AccountingKeys.add.ar : AccountingKeys.add.en), findsNothing);
            expect(find.text(rtl ? AccountingKeys.chart.ar : AccountingKeys.chart.en), findsOneWidget);
          });
        }
      }
    }
  }

  testWidgets('direct mapping link and tab route switching', (tester) async {
    useTranslations(const Locale('en'));
    final access = await accessFor(const Permission('accounting.manage'));
    addTearDown(access.close);
    final router = GoRouter(
      initialLocation: '/accounting/mapping?missing=1',
      routes: [
        for (final path in ['/accounting/chart', '/accounting/mapping'])
          GoRoute(path: path, builder: (_, state) => BlocProvider.value(
            value: access,
            child: Scaffold(body: AccountingScreen(
              mapping: path.endsWith('mapping'), query: state.uri.queryParameters,
              createCubit: () => AccountingCubit(TestLedger(), access),
            )),
          )),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(buildTestApp(router: router, direction: TextDirection.ltr));
    await tester.pumpAndSettle();
    expect(find.text(AccountingKeys.clear.en), findsOneWidget);
    await tester.tap(find.text(AccountingKeys.chart.en));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/accounting/chart');
    expect(find.text(AccountingKeys.add.en), findsOneWidget);
  });

  test('Cubit reports loading, failure and retry', () async {
    final access = await accessFor(const Permission('accounting.view'));
    final repo = TestLedger()..fail = true;
    final cubit = AccountingCubit(repo, access);
    addTearDown(cubit.close);
    addTearDown(access.close);
    expect(cubit.state, isA<AccountingLoading>());
    await cubit.load();
    expect(cubit.state, isA<AccountingFailed>());
    repo.fail = false;
    await cubit.load();
    expect(cubit.state, isA<AccountingReady>());
  });

  testWidgets('accounting-only reader sees finance overview cards', (tester) async {
    useTranslations(const Locale('en'));
    final access = await accessFor(const Permission('accounting.view'));
    addTearDown(access.close);
    await tester.pumpWidget(buildTestApp(home: BlocProvider.value(
      value: access, child: const Scaffold(body: FinanceOverviewScreen()),
    )));
    await tester.pumpAndSettle();
    expect(find.text(AccountingKeys.chart.en), findsOneWidget);
    expect(find.text(AccountingKeys.mapping.en), findsOneWidget);
  });
}
