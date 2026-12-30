import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/accounting/data/accounting_remote.dart';
import 'package:accounting_software/app/features/accounting/data/accounting_repository_impl.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_models.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_repository.dart';
import 'package:accounting_software/app/features/accounting/presentation/accounting_cubit.dart';
import 'package:accounting_software/app/features/accounting/presentation/accounting_screen.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/accounting_keys.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';
import 'account_tree_test.dart' show account;
import 'accounting_repository_test.dart' show RecordingApi;
import 'accounting_screen_test.dart' show DeferredLedger, TestAccess, TestLedger, accessFor;

const _failure = ServerFailure();
const _currency = CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD');
final _balance = AccountBalance(2, Decimal.parse('25'), Decimal.zero, Decimal.parse('25'));

AccountingSnapshot _snapshot({
  Failure? balancesFailure,
  Failure? currencyFailure,
  Failure? mappingsFailure,
}) => AccountingSnapshot(
  accounts: [account(1), account(2, parent: 1, postable: true)],
  mappings: const [],
  balances: {if (balancesFailure == null) 2: _balance},
  baseCurrency: currencyFailure == null ? _currency : null,
  counts: const AccountCounts(2, 2, 1),
  balancesFailure: balancesFailure,
  currencyFailure: currencyFailure,
  mappingsFailure: mappingsFailure,
);

class _DisplayRemote extends AccountingRemote {
  _DisplayRemote(RecordingApi api) : super(api);
  bool currencyFails = true;
  int balanceReads = 0;
  int currencyReads = 0;

  @override
  Future<ApiResult<List<AccountBalance>>> readBalances() async {
    balanceReads++;
    return ApiSuccess([_balance]);
  }

  @override
  Future<ApiResult<CurrencyDisplay?>> baseCurrency() async {
    currencyReads++;
    return currencyFails
        ? ApiFailure(ApiException.conflict(errorCode: 'ERP16'))
        : const ApiSuccess(_currency);
  }
}

class _MappingRemote extends _DisplayRemote {
  _MappingRemote(super.api);
  int mappingReads = 0;

  @override
  Future<ApiResult<List<AccountMapping>>> readMappings() async {
    mappingReads++;
    return const ApiSuccess([AccountMapping('AR_CUSTOMERS', null, 2)]);
  }
}

class _MappingFailureLedger extends TestLedger {
  int accountWrites = 0;

  @override
  Future<Either<Failure, AccountingSnapshot>> load() async =>
      Right(_snapshot(mappingsFailure: _failure));

  @override
  Future<Either<Failure, GlAccount>> save(
    AccountDraft draft, {
    GlAccount? original,
  }) async {
    accountWrites++;
    return Right(account(3, postable: true));
  }
}

class _DisplayLedger extends DeferredLedger {
  final displayRequests = <Completer<AccountingSnapshot>>[];

  @override
  Future<AccountingSnapshot> retryDisplay(AccountingSnapshot snapshot) {
    final pending = Completer<AccountingSnapshot>();
    displayRequests.add(pending);
    return pending.future;
  }
}

void main() {
  test('retrying failed mappings keeps the existing chart and balances', () async {
    final api = RecordingApi();
    final remote = _MappingRemote(api);
    final repo = AccountingRepositoryImpl(remote);
    final original = _snapshot(mappingsFailure: _failure);

    final result = await repo.retryData(original, AccountingDataRead.mappings);

    expect(result.accounts, same(original.accounts));
    expect(result.balances, same(original.balances));
    expect(result.globalMapping('AR_CUSTOMERS')?.accountId, 2);
    expect(result.mappingsFailure, isNull);
    expect(remote.mappingReads, 1);
    expect(remote.balanceReads, 0);
    expect(remote.currencyReads, 0);
    expect(api.reads, isEmpty);
  });

  test('mapping failures allow account creation but block removing postability', () async {
    final access = await accessFor(const Permission('accounting.manage'));
    final repo = _MappingFailureLedger();
    final cubit = AccountingCubit(repo, access);
    addTearDown(cubit.close);
    addTearDown(access.close);
    await cubit.load();

    const added = AccountDraft(
      code: 'A3',
      name: 'New account',
      type: AccountType.asset,
      normalBalance: NormalBalance.debit,
      postable: true,
      active: true,
    );
    expect((await cubit.save(added)).isRight(), isTrue);

    final old = account(2, parent: 1, postable: true);
    final restricted = AccountDraft(
      parentId: old.parentId,
      code: old.code,
      name: old.name,
      type: old.type,
      normalBalance: old.normalBalance,
      postable: false,
      active: true,
    );
    final rejected = await cubit.save(restricted, original: old);
    expect(rejected.fold<Failure?>((failure) => failure, (_) => null), same(_failure));
    expect(repo.accountWrites, 1);
  });

  test('retry reads only failed display data and preserves independent failures', () async {
    final api = RecordingApi();
    final remote = _DisplayRemote(api);
    final repo = AccountingRepositoryImpl(remote);
    final original = _snapshot(
      balancesFailure: _failure, currencyFailure: _failure, mappingsFailure: _failure,
    );

    final partial = await repo.retryDisplay(original);
    expect(remote.balanceReads, 1);
    expect(remote.currencyReads, 1);
    expect(partial.accounts, same(original.accounts));
    expect(partial.mappings, same(original.mappings));
    expect(partial.counts, same(original.counts));
    expect(partial.mappingsFailure, same(_failure));
    expect(partial.balances[2], same(_balance));
    expect(partial.balancesFailure, isNull);
    expect(partial.currencyFailure, isNotNull);
    expect(partial.baseCurrency, isNull);

    remote.currencyFails = false;
    final result = await repo.retryDisplay(partial);
    expect(remote.balanceReads, 1);
    expect(remote.currencyReads, 2);
    expect(result.balances, same(partial.balances));
    expect(result.baseCurrency, same(_currency));
    expect(result.currencyFailure, isNull);
    expect(result.mappingsFailure, same(_failure));
    expect(await repo.retryDisplay(result), same(result));
    expect(remote.balanceReads, 1);
    expect(remote.currencyReads, 2);
    expect(api.reads, isEmpty);
  });

  test('a balance-only retry retains the already known base currency', () async {
    final api = RecordingApi();
    final remote = _DisplayRemote(api);
    final repo = AccountingRepositoryImpl(remote);
    final original = _snapshot(balancesFailure: _failure);
    final result = await repo.retryDisplay(original);
    expect(remote.balanceReads, 1);
    expect(remote.currencyReads, 0);
    expect(result.baseCurrency, same(original.baseCurrency));
    expect(result.balances[2], same(_balance));
    expect(result.balancesFailure, isNull);
    expect(api.reads, isEmpty);
  });

  test('duplicate display retries keep ready data and an older retry cannot replace a full load', () async {
    final access = await accessFor(const Permission('accounting.view'));
    final repo = _DisplayLedger();
    final cubit = AccountingCubit(repo, access);
    addTearDown(cubit.close);
    addTearDown(access.close);
    final initial = _snapshot(balancesFailure: _failure);
    final load = cubit.load();
    repo.requests.single.complete(Right(initial));
    await load;

    final retry = cubit.retryDisplay();
    await cubit.retryDisplay();
    expect(repo.displayRequests, hasLength(1));
    expect(repo.requests, hasLength(1));
    final pending = cubit.state as AccountingReady;
    expect(pending.snapshot, same(initial));
    expect(pending.retryingDisplay, isTrue);

    final latest = _snapshot();
    final reload = cubit.load();
    repo.requests.last.complete(Right(latest));
    await reload;
    repo.displayRequests.single.complete(_snapshot());
    await retry;
    final ready = cubit.state as AccountingReady;
    expect(ready.snapshot, same(latest));
    expect(ready.retryingDisplay, isFalse);
  });

  test('a display retry from a prior branch is ignored after a scope reload', () async {
    final source = TestAccess({const Permission('accounting.view')}, branches: const [
      AccessBranch(id: 1, code: 'A', name: 'A', canView: true, canOperate: true),
      AccessBranch(id: 2, code: 'B', name: 'B', canView: true, canOperate: true),
    ]);
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(source));
    await access.load(preferredBranchId: 1);
    final repo = _DisplayLedger();
    final cubit = AccountingCubit(repo, access);
    addTearDown(cubit.close);
    addTearDown(access.close);
    final initial = cubit.load();
    repo.requests.single.complete(Right(_snapshot(currencyFailure: _failure)));
    await initial;

    final retry = cubit.retryDisplay();
    await access.selectBranch(2);
    final reload = cubit.accessChanged();
    expect(repo.requests, hasLength(2));
    repo.displayRequests.single.complete(_snapshot());
    await retry;
    expect(cubit.state, isA<AccountingLoading>());

    final latest = _snapshot(currencyFailure: _failure);
    repo.requests.last.complete(Right(latest));
    await reload;
    final ready = cubit.state as AccountingReady;
    expect(ready.snapshot, same(latest));
    expect(ready.retryingDisplay, isFalse);
  });

  testWidgets('chart retains expansion and unavailable balance throughout a display retry', (tester) async {
    useTranslations(const Locale('en'));
    final access = await accessFor(const Permission('accounting.view'));
    addTearDown(access.close);
    final repo = _DisplayLedger();
    final original = _snapshot(balancesFailure: _failure, currencyFailure: _failure);
    setScreenSize(tester, const Size(1024, 1400));
    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.ltr,
      home: BlocProvider.value(
        value: access,
        child: Scaffold(body: AccountingScreen(
          mapping: false, query: const {},
          createCubit: () => AccountingCubit(repo, access),
        )),
      ),
    ));
    repo.requests.single.complete(Right(original));
    await tester.pumpAndSettle();

    final child = find.text('Account 2');
    final unavailable = find.text(AccountingKeys.unavailable.en);
    final retry = find.byWidgetPredicate((widget) =>
        widget is AppButton && widget.labelKey == AccountingKeys.retryDisplay);
    expect(retry, findsOneWidget);
    expect(child, findsNothing);
    await tester.tap(find.text(AccountingKeys.expand.en));
    await tester.pumpAndSettle();
    expect(child, findsOneWidget);
    expect(unavailable, findsOneWidget);

    await tester.tap(retry);
    await tester.pump();
    expect(repo.requests, hasLength(1));
    expect(repo.displayRequests, hasLength(1));
    expect(tester.widget<AppButton>(retry).isLoading, isTrue);
    expect(child, findsOneWidget);
    expect(unavailable, findsOneWidget);

    repo.displayRequests.single.complete(_snapshot());
    await tester.pumpAndSettle();
    expect(child, findsOneWidget);
    expect(unavailable, findsNothing);
    expect(retry, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
