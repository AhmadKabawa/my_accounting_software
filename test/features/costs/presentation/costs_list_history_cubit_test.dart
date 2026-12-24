import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_history_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_cubit.dart';

class _TestCostsHistoryCubit extends CostsHistoryCubit {
  _TestCostsHistoryCubit({
    required CostsRepository repository,
    required FlashMessages flashMessages,
  }) : super(repository: repository, flashMessages: flashMessages);

  Future<void> applyTestQuery(CostsHistoryQuery query) =>
      applyQueryAndLoad(query);
}

class _CostsRepositoryFake implements CostsRepository {
  final costQueries = <CostsQuery>[];
  final historyQueries = <CostsHistoryQuery>[];
  @override
  bool searchWasTruncated = false;
  bool failCosts = false;
  bool failHistory = false;

  @override
  Future<Either<Failure, PagedResult<CostEntry>>> getCosts(
    CostsQuery query,
  ) async {
    costQueries.add(query);
    if (failCosts) return const Left(NetworkFailure());
    return const Right(
      PagedResult(
        items: <CostEntry>[],
        totalCount: 0,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Either<Failure, PagedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    int? productId,
    DateTime? from,
    DateTime? to,
  }) async {
    historyQueries.add(
      CostsHistoryQuery(
        page: page,
        pageSize: pageSize,
        search: productId?.toString() ?? '',
        from: from,
        to: to,
      ),
    );
    if (failHistory) return const Left(NetworkFailure());
    return const Right(
      PagedResult(
        items: <CostAdjustment>[],
        totalCount: 0,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('cost list filters reset paging and reject unsupported sorts', () async {
    final repository = _CostsRepositoryFake();
    final cubit = CostsListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
    );

    await cubit.load();
    expect(cubit.searchWasTruncated, isFalse);
    await cubit.setPage(3);
    await cubit.setCurrency(4);
    expect(cubit.state.query.page, 1);
    expect(cubit.state.query.currencyId, 4);
    final count = repository.costQueries.length;

    await cubit.setSort('product_name', true);
    expect(repository.costQueries, hasLength(count));

    await cubit.setSort('average_cost', true);
    expect(cubit.state.query.sort, 'average_cost');
    expect(cubit.state.query.ascending, isTrue);
    expect(cubit.state.query.page, 1);

    await cubit.setCurrency(null);
    expect(cubit.state.query.currencyId, isNull);
    await cubit.close();
  });

  test('cost list retry reissues the last server query', () async {
    final repository = _CostsRepositoryFake()..failCosts = true;
    final cubit = CostsListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
    );

    await cubit.load();
    expect(cubit.state.failure, isNotNull);
    repository.failCosts = false;
    await cubit.refresh();

    expect(repository.costQueries, hasLength(2));
    expect(cubit.state.failure, isNull);
    await cubit.close();
  });

  test(
    'history product and date filters reset pagination and are retained',
    () async {
      final repository = _CostsRepositoryFake();
      final cubit = _TestCostsHistoryCubit(
        repository: repository,
        flashMessages: FlashMessages(),
      );
      final from = DateTime.utc(2026, 1, 1);
      final to = DateTime.utc(2026, 1, 31);

      await cubit.load();
      await cubit.setPage(4);
      await cubit.applyTestQuery(cubit.state.query.withSearch('19'));
      expect(cubit.state.query.page, 1);
      expect(cubit.state.query.search, '19');

      await cubit.setDateRange(from: from, to: to);
      expect(cubit.state.query.from, from);
      expect(cubit.state.query.to, to);
      expect(repository.historyQueries.last.search, '19');
      expect(
        repository.historyQueries.last.from,
        DateTime.utc(2025, 12, 31, 21),
      );
      expect(repository.historyQueries.last.to, DateTime.utc(2026, 1, 30, 21));

      final requestCount = repository.historyQueries.length;
      await cubit.setDateRange(from: to, to: from);
      expect(repository.historyQueries, hasLength(requestCount));

      await cubit.applyQueryAndLoad(cubit.state.query.withSearch(''));
      expect(cubit.state.query.search, isEmpty);
      await cubit.close();
    },
  );

  test('history retry preserves the selected product filter', () async {
    final repository = _CostsRepositoryFake()..failHistory = true;
    final cubit = _TestCostsHistoryCubit(
      repository: repository,
      flashMessages: FlashMessages(),
    );

    await cubit.load();
    await cubit.applyQueryAndLoad(cubit.state.query.withSearch('7'));
    expect(cubit.state.failure, isNotNull);
    repository.failHistory = false;
    await cubit.refresh();

    expect(repository.historyQueries.last.search, '7');
    expect(cubit.state.failure, isNull);
    await cubit.close();
  });
}
