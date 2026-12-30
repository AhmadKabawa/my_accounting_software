import 'dart:async';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_failure_keys.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_models.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_repository.dart';
import 'package:accounting_software/app/features/accounting/presentation/accounting_cubit.dart';
import 'package:accounting_software/app/features/accounting/presentation/accounting_screen.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/accounting_keys.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_matrix.dart';
import 'account_tree_test.dart' show account;

class TestAccess implements AccessRepository {
  TestAccess(this.permissions, {this.branches = const []});
  Set<Permission> permissions;
  final List<AccessBranch> branches;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(userId: 'test', username: 'test', email: null,
      isSuperAdmin: false, roles: const [], permissions: permissions,
      branches: branches, warehouses: const [], posTerminals: const []),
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
  Future<AccountingSnapshot> retryDisplay(AccountingSnapshot snapshot) =>
      throw UnimplementedError();

  @override
  Future<AccountingSnapshot> retryData(
    AccountingSnapshot snapshot,
    AccountingDataRead read,
  ) => throw UnimplementedError();

  @override
  Future<Either<Failure, GlAccount>> save(AccountDraft draft, {GlAccount? original}) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, AccountMapping>> upsert(
    AccountMapping mapping, {
    AccountMapping? original,
  }) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping) =>
      throw UnimplementedError();
}

class DeferredLedger extends TestLedger {
  final requests = <Completer<Either<Failure, AccountingSnapshot>>>[];

  @override
  Future<Either<Failure, AccountingSnapshot>> load() {
    final pending = Completer<Either<Failure, AccountingSnapshot>>();
    requests.add(pending);
    return pending.future;
  }
}

class DeferredMutationLedger extends DeferredLedger {
  int deleteCalls = 0;
  @override
  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping) async {
    deleteCalls++;
    return const Left(ServerFailure());
  }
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

  testWidgets('chart reloads only when its effective access scope changes', (tester) async {
    useTranslations(const Locale('en'));
    const read = Permission('accounting.view');
    final authorization = TestAccess({read}, branches: const [
      AccessBranch(id: 1, code: 'A', name: 'A', canView: true, canOperate: true),
      AccessBranch(id: 2, code: 'B', name: 'B', canView: true, canOperate: true),
    ]);
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    addTearDown(access.close);
    await access.load(preferredBranchId: 1);
    final repository = DeferredLedger();
    late AccountingCubit cubit;
    setScreenSize(tester, const Size(900, 900));
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider.value(
        value: access,
        child: Scaffold(body: AccountingScreen(
          mapping: false, query: const {},
          createCubit: () => cubit = AccountingCubit(repository, access),
        )),
      ),
    ));
    expect(repository.requests, hasLength(1));
    final chart = await TestLedger().load();
    repository.requests.single.complete(chart);
    await tester.pumpAndSettle();
    expect(cubit.state, isA<AccountingReady>());

    authorization.permissions = {read, const Permission('sales.view')};
    await access.load();
    await tester.pump();
    expect(repository.requests, hasLength(1));
    expect(cubit.state, isA<AccountingReady>());

    await access.selectBranch(2);
    await tester.pump();
    expect(repository.requests, hasLength(2));
    expect(cubit.state, isA<AccountingLoading>());

    authorization.permissions = {};
    await access.load();
    repository.requests.last.complete(chart);
    await tester.pumpAndSettle();
    expect(repository.requests, hasLength(2));
    expect(cubit.state, isA<AccountingDenied>());
  });

  testWidgets('chart commits a search once per typing burst and cancels on route exit', (tester) async {
    useTranslations(const Locale('en'));
    final access = await accessFor(const Permission('accounting.view'));
    addTearDown(access.close);
    final repository = TestLedger();
    final router = GoRouter(
      initialLocation: '/accounting/chart?sort=name',
      routes: [
        for (final path in ['/accounting/chart', '/accounting/mapping'])
          GoRoute(path: path, builder: (_, state) => BlocProvider.value(
            value: access,
            child: Scaffold(body: AccountingScreen(
              mapping: path.endsWith('mapping'), query: state.uri.queryParameters,
              createCubit: () => AccountingCubit(repository, access),
            )),
          )),
      ],
    );
    addTearDown(router.dispose);
    setScreenSize(tester, const Size(1024, 850));
    await tester.pumpWidget(buildTestApp(router: router, direction: TextDirection.ltr));
    await tester.pumpAndSettle();
    final changes = <Uri>[];
    router.routeInformationProvider.addListener(() {
      changes.add(router.routeInformationProvider.value.uri);
    });
    final input = find.byType(EditableText);
    await tester.enterText(input, 'A');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.enterText(input, 'A2');
    await tester.pump(const Duration(milliseconds: 50));
    expect(changes, isEmpty);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(changes.single.queryParameters, {'sort': 'name', 'q': 'A2'});

    await tester.enterText(input, 'stale');
    // The tab widget commits its route after an animation. Navigate directly
    // so this case covers an exit that occurs before the search deadline.
    router.go('/accounting/mapping');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.routeInformationProvider.value.uri.path, '/accounting/mapping');
    expect(changes.any((uri) => uri.queryParameters['q'] == 'stale'), isFalse);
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

  test('latest request wins over an older failed load', () async {
    final access = await accessFor(const Permission('accounting.view'));
    final repo = DeferredLedger();
    final cubit = AccountingCubit(repo, access);
    addTearDown(cubit.close);
    addTearDown(access.close);
    final first = cubit.load();
    final second = cubit.load();
    repo.requests[1].complete(await TestLedger().load());
    await second;
    expect(cubit.state, isA<AccountingReady>());
    repo.requests[0].complete(const Left(ServerFailure()));
    await first;
    expect(cubit.state, isA<AccountingReady>());
  });

  for (final returnToOriginalBranch in [false, true]) {
    test('branch change during write validation is refused (A-B-A=$returnToOriginalBranch)', () async {
      final source = TestAccess({const Permission('accounting.manage')}, branches: const [
        AccessBranch(id: 10, code: 'A', name: 'A', canView: true, canOperate: true),
        AccessBranch(id: 20, code: 'B', name: 'B', canView: true, canOperate: true),
      ]);
      final access = AccessCubit(getMyAccess: GetMyAccessUseCase(source));
      await access.load(preferredBranchId: 10);
      final repo = DeferredMutationLedger();
      final cubit = AccountingCubit(repo, access);
      addTearDown(cubit.close);
      addTearDown(access.close);
      const mapping = AccountMapping('AR_CUSTOMERS', 10, 2);
      final write = cubit.deleteOverride(mapping);
      expect(repo.requests, hasLength(1));
      await access.selectBranch(20);
      if (returnToOriginalBranch) await access.selectBranch(10);
      expect(cubit.canManage, isTrue);
      expect(cubit.canOperateBranch(10), isTrue);
      repo.requests.single.complete(Right(AccountingSnapshot(
        accounts: [account(1), account(2, parent: 1, postable: true)],
        mappings: const [mapping], balances: const {}, baseCurrency: null,
      )));
      final result = await write;
      expect(result.fold((failure) => failure.messageKey, (_) => null), AccountingFailureKeys.forbidden);
      expect(repo.deleteCalls, 0);
      expect(repo.requests, hasLength(1));
    });
  }

  test('concurrent mutations and reader mutations are refused', () async {
    final access = await accessFor(const Permission('accounting.manage'));
    final repo = DeferredLedger();
    final cubit = AccountingCubit(repo, access);
    addTearDown(cubit.close);
    addTearDown(access.close);
    const mapping = AccountMapping('AR_CUSTOMERS', null, 2);
    final first = cubit.upsert(mapping);
    expect((await cubit.upsert(mapping)).isLeft(), isTrue);
    expect(repo.requests, hasLength(1));
    repo.requests.single.complete(const Left(ServerFailure()));
    expect((await first).isLeft(), isTrue);
    final reader = await accessFor(const Permission('accounting.view'));
    final readCubit = AccountingCubit(repo, reader);
    addTearDown(readCubit.close);
    addTearDown(reader.close);
    expect((await readCubit.upsert(mapping)).isLeft(), isTrue);
    expect(repo.requests, hasLength(1));
  });
}
