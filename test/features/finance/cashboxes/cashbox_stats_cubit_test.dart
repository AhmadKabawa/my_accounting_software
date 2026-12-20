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
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_stats_cubit.dart';

class _Repository extends Mock implements CashboxesRepository {}
class _Access extends Mock implements AccessRepository {}

void main() {
  late _Repository repository;
  late AccessCubit access;

  setUp(() async {
    registerFallbackValue(const CashboxQuery());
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

  test('status cards use server totals and retain branch/currency scope', () async {
    final queries = <CashboxQuery>[];
    when(() => repository.cashboxes(any())).thenAnswer((invocation) async {
      final query = invocation.positionalArguments.single as CashboxQuery;
      queries.add(query);
      final count = query.active == true ? 7 : query.active == false ? 3 : 10;
      return Right(PaginatedResult<Cashbox>(
        items: const [], totalCount: count, currentPage: 1, totalPages: 1,
      ));
    });
    final cubit = CashboxStatsCubit(repository, CashboxAccess(access));
    await cubit.load(const CashboxQuery(branchId: 5, currencyId: 8));
    expect(cubit.state.total, 10);
    expect(cubit.state.active, 7);
    expect(cubit.state.inactive, 3);
    expect(queries, hasLength(3));
    for (final query in queries) {
      expect(query.branchId, 5);
      expect(query.currencyId, 8);
      expect(query.pageSize, 1);
    }
    await cubit.close();
  });

  test('failed count is unavailable rather than a fabricated zero', () async {
    when(() => repository.cashboxes(any())).thenAnswer((_) async =>
      const Left(UnexpectedFailure()));
    final cubit = CashboxStatsCubit(repository, CashboxAccess(access));
    await cubit.load(const CashboxQuery());
    expect(cubit.state.total, isNull);
    expect(cubit.state.active, isNull);
    expect(cubit.state.inactive, isNull);
    await cubit.close();
  });

  test('a stale response cannot replace counts for the newest query', () async {
    final pending = <Completer<Either<Failure, PaginatedResult<Cashbox>>>>[
      for (var i = 0; i < 6; i++)
        Completer<Either<Failure, PaginatedResult<Cashbox>>>(),
    ];
    var next = 0;
    when(() => repository.cashboxes(any())).thenAnswer(
      (_) => pending[next++].future,
    );
    final cubit = CashboxStatsCubit(repository, CashboxAccess(access));
    final oldLoad = cubit.load(const CashboxQuery(branchId: 5));
    final newLoad = cubit.load(const CashboxQuery(branchId: 6));

    for (var i = 3; i < 6; i++) {
      pending[i].complete(Right(PaginatedResult<Cashbox>(
        items: const [], totalCount: 20 + i, currentPage: 1, totalPages: 1,
      )));
    }
    await newLoad;
    expect(cubit.state.total, 23);
    expect(cubit.state.active, 24);
    expect(cubit.state.inactive, 25);

    for (var i = 0; i < 3; i++) {
      pending[i].complete(Right(PaginatedResult<Cashbox>(
        items: const [], totalCount: i + 1, currentPage: 1, totalPages: 1,
      )));
    }
    await oldLoad;
    expect(cubit.state.total, 23);
    expect(cubit.state.active, 24);
    expect(cubit.state.inactive, 25);
    await cubit.close();
  });

  test('clearing branch, currency and status removes active filters', () {
    const filtered = CashboxQuery(
      branchId: 5, currencyId: 8, active: true, search: 'till',
    );
    final cleared = filtered.cleared();
    expect(cleared.branchId, isNull);
    expect(cleared.currencyId, isNull);
    expect(cleared.active, isNull);
    expect(cleared.search, isEmpty);
    expect(cleared.hasActiveFilters, isFalse);
  });
}
