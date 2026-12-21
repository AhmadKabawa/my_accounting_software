import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/data/finance_master_remote.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/data/finance_master_repository_impl.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_failure_keys.dart';

class _UnusedApi implements IApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}


class _PagedGlApi implements IApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  final requestedPages = <int>[];

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.standard,
    int page = 1,
    int limit = 20,
  }) async {
    requestedPages.add(page);
    final count = page == 1 ? 100 : 1;
    final raw = List.generate(count, (index) {
      final id = (page - 1) * 100 + index + 1;
      return <String, dynamic>{
        'id': id,
        'code': 'GL$id',
        'name': 'Account $id',
      };
    });
    return ApiSuccess(PaginatedResult<T>(
      items: raw.map(fromJson).toList(),
      totalCount: 101,
      currentPage: page,
      totalPages: 2,
    ));
  }
}

class _DuplicateRemote extends FinanceMasterRemote {
  _DuplicateRemote() : super(_UnusedApi());

  @override
  Future<ApiResult<FinanceMasterRow>> save(
    FinanceMasterDraft draft,
    FinanceMasterRow? original,
  ) async => ApiFailure(ApiException.conflict(errorCode: '23505'));
}

void main() {

  test('GL picker loads every server page, not only the first 100 rows', () async {
    final api = _PagedGlApi();
    final result = await FinanceMasterRemote(api).glAccounts();

    expect(api.requestedPages, [1, 2]);
    expect(result, isA<ApiSuccess<List<FinanceGlAccount>>>());
    final rows = (result as ApiSuccess<List<FinanceGlAccount>>).data;
    expect(rows, hasLength(101));
    expect(rows.first.id, 1);
    expect(rows.last.id, 101);
  });


  test('SQLSTATE 23505 is mapped to the localized duplicate-code failure', () async {
    final repository = FinanceMasterRepositoryImpl(_DuplicateRemote());
    const draft = FinanceMasterDraft(
      kind: FinanceMasterKind.expenseCategory,
      name: 'Office supplies',
      code: 'OFFICE',
    );

    final result = await repository.save(draft);

    expect(
      result.fold((failure) => failure.messageKey, (_) => null),
      FinanceMasterFailureKeys.duplicate,
    );
  });
}
