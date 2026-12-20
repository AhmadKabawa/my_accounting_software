import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_stats_cubit.dart';

class _Repository extends Mock implements FinancialAccountsRepository {}
class _Access extends Mock implements AccessRepository {}

void main() {
  late _Repository repository;
  late AccessCubit access;

  setUp(() async {
    registerFallbackValue(const FinancialAccountQuery());
    repository = _Repository();
    final accessRepository = _Access();
    when(accessRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'u', username: 'u', email: null, isSuperAdmin: false,
        roles: [], permissions: {Permissions.finance.view},
        branches: const [
          AccessBranch(
            id: 5, code: 'B5', name: 'Branch 5',
            canView: true, canOperate: false,
          ),
        ],
        warehouses: [], posTerminals: [],
      ),
    ));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepository));
    await access.load();
  });

  tearDown(() => access.close());

  test('status and account-type cards use independent server totals', () async {
    final queries = <FinancialAccountQuery>[];
    when(() => repository.accounts(any())).thenAnswer((invocation) async {
      final query =
          invocation.positionalArguments.single as FinancialAccountQuery;
      queries.add(query);
      final count = query.active == true ? 6
          : query.active == false ? 4
          : query.type == FinancialAccountType.cash ? 7
          : query.type == FinancialAccountType.bank ? 3 : 10;
      return Right(PaginatedResult<FinancialAccount>(
        items: const [], totalCount: count, currentPage: 1, totalPages: 1,
      ));
    });
    final cubit = FinancialAccountStatsCubit(
      repository, FinancialAccountAccess(access),
    );
    await cubit.load(const FinancialAccountQuery());
    expect(cubit.state.total, 10);
    expect(cubit.state.active, 6);
    expect(cubit.state.inactive, 4);
    expect(cubit.state.cash, 7);
    expect(cubit.state.bank, 3);
    expect(queries, hasLength(5));
    expect(queries.every((query) => query.pageSize == 1), isTrue);
    await cubit.close();
  });

  test('a stale response cannot replace counts for the newest query', () async {
    final pending =
        <Completer<Either<Failure, PaginatedResult<FinancialAccount>>>>[
      for (var i = 0; i < 10; i++)
        Completer<Either<Failure, PaginatedResult<FinancialAccount>>>(),
    ];
    var next = 0;
    when(() => repository.accounts(any())).thenAnswer(
      (_) => pending[next++].future,
    );
    final cubit = FinancialAccountStatsCubit(
      repository, FinancialAccountAccess(access),
    );
    final oldLoad = cubit.load(const FinancialAccountQuery(search: 'old'));
    final newLoad = cubit.load(const FinancialAccountQuery(search: 'new'));

    for (var i = 5; i < 10; i++) {
      pending[i].complete(Right(PaginatedResult<FinancialAccount>(
        items: const [], totalCount: 30 + i, currentPage: 1, totalPages: 1,
      )));
    }
    await newLoad;
    expect(cubit.state.total, 35);
    expect(cubit.state.active, 36);
    expect(cubit.state.inactive, 37);
    expect(cubit.state.cash, 38);
    expect(cubit.state.bank, 39);

    for (var i = 0; i < 5; i++) {
      pending[i].complete(Right(PaginatedResult<FinancialAccount>(
        items: const [], totalCount: i + 1, currentPage: 1, totalPages: 1,
      )));
    }
    await oldLoad;
    expect(cubit.state.total, 35);
    expect(cubit.state.active, 36);
    expect(cubit.state.inactive, 37);
    expect(cubit.state.cash, 38);
    expect(cubit.state.bank, 39);
    await cubit.close();
  });

  test('clearing status and type removes active filters', () {
    const filtered = FinancialAccountQuery(
      active: true, type: FinancialAccountType.bank, search: 'till',
    );
    final cleared = filtered.cleared();
    expect(cleared.active, isNull);
    expect(cleared.type, isNull);
    expect(cleared.search, isEmpty);
    expect(cleared.hasActiveFilters, isFalse);
  });
}
