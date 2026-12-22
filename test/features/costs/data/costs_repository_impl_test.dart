import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/costs/data/costs_remote_data_source.dart';
import 'package:accounting_software/app/features/costs/data/costs_repository_impl.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';

class _CostsRemoteFake implements CostsRemoteDataSource {
  ApiResult<List<CostCurrency>> currencies = const ApiSuccess(<CostCurrency>[]);
  ApiResult<PaginatedResult<CostEntry>> costs = const ApiSuccess(
    PaginatedResult(
      items: <CostEntry>[],
      totalCount: 0,
      currentPage: 1,
      totalPages: 1,
    ),
  );
  CostsQuery? lastQuery;
  bool truncated = false;

  @override
  bool get searchWasTruncated => truncated;

  @override
  Future<ApiResult<List<CostCurrency>>> getActiveCurrencies() async =>
      currencies;

  @override
  Future<ApiResult<PaginatedResult<CostEntry>>> getCosts(
    CostsQuery query,
  ) async {
    lastQuery = query;
    return costs;
  }

  int batchCalls = 0;
  List<int> batchIds = [];
  @override
  Future<ApiResult<CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
  }) async {
    batchCalls++;
    batchIds = variantIds;
    return ApiSuccess(
      CostBatchResult(batchId: 'batch', affectedCount: variantIds.length),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'partial variant scope uses exactly one atomic batch and rejects invalid input',
    () async {
      final remote = _CostsRemoteFake();
      final repository = CostsRepositoryImpl(remote);
      final result = await repository.setVariantsCost(
        variantIds: [2, 3, 2],
        cost: '10',
        currencyId: 1,
        reason: 'test',
      );
      expect(result.isRight(), isTrue);
      expect(remote.batchCalls, 1);
      expect(remote.batchIds, [2, 3]);
      expect(
        (await repository.setVariantsCost(
          variantIds: [],
          cost: '10',
          currencyId: 1,
          reason: 'test',
        )).isLeft(),
        isTrue,
      );
      expect(
        (await repository.setVariantsCost(
          variantIds: [2],
          cost: '10',
          currencyId: 1,
          reason: '',
        )).isLeft(),
        isTrue,
      );
      expect(remote.batchCalls, 1);
    },
  );
  test('maps a paginated remote success into the domain page result', () async {
    final remote = _CostsRemoteFake();
    final repository = CostsRepositoryImpl(remote);
    const query = CostsQuery(page: 3, pageSize: 10);
    remote.costs = const ApiSuccess(
      PaginatedResult(
        items: <CostEntry>[],
        totalCount: 21,
        currentPage: 3,
        totalPages: 3,
      ),
    );

    final result = await repository.getCosts(query);

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('Expected a successful page'), (page) {
      expect(page.totalCount, 21);
      expect(page.currentPage, 3);
      expect(page.totalPages, 3);
    });
    expect(remote.lastQuery, query);
    expect(repository.searchWasTruncated, isFalse);
    remote.truncated = true;
    expect(repository.searchWasTruncated, isTrue);
  });

  test('maps permission exceptions to typed permission failures', () async {
    final remote = _CostsRemoteFake()
      ..currencies = ApiFailure<List<CostCurrency>>(PermissionException());
    final repository = CostsRepositoryImpl(remote);

    final result = await repository.getActiveCurrencies();

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure, isA<PermissionFailure>()),
      (_) => fail('Expected a permission failure'),
    );
  });
}
