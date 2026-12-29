import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll_query.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense_query.dart';
import 'package:accounting_software/app/features/finance/revaluation/data/revaluation_remote.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation_query.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api extends Fake implements IApiClient {
  final calls = <(String, Object?)>[];
  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    calls.add((path.toStringPath(), data));
    return ApiFailure(ApiException.notFound(errorCode: 'PGRST202'));
  }
}

void main() {
  test('payroll page does not fall back to unpaginated read', () async {
    final api = _Api();
    expect(
      await PayrollRemote(api).page(7, const PayrollQuery(page: 2)),
      isA<ApiFailure>(),
    );
    expect(api.calls.single.$1, '/rest/v1/rpc/get_payroll_month_page');
    expect(api.calls.single.$2, {
      'p_branch': 7,
      'p_month': null,
      'p_search': '',
      'p_employee': null,
      'p_status': null,
      'p_sort': 'name',
      'p_ascending': true,
      'p_page': 2,
      'p_limit': 25,
    });
  });
  test('deferred page does not fall back to legacy read', () async {
    final api = _Api();
    await expectLater(
      DeferredExpenseRemote(api).page(
        7,
        const DeferredExpenseQuery(sort: DeferredExpenseSort.date, page: 2),
      ),
      throwsA(isA<ApiException>()),
    );
    expect(api.calls.single.$1, '/rest/v1/rpc/get_deferred_expense_page');
    expect(api.calls.single.$2, {
      'p_branch': 7,
      'p_search': '',
      'p_filter': null,
      'p_sort': 'date',
      'p_ascending': false,
      'p_page': 2,
      'p_limit': 25,
    });
  });
  test('revaluation page does not fall back to period read', () async {
    final api = _Api();
    expect(
      await RevaluationRemote(
        api,
      ).page(7, RevaluationQuery(sort: RevaluationSort.values.first, page: 2)),
      isA<ApiFailure>(),
    );
    expect(api.calls.single.$1, '/rest/v1/rpc/get_fx_revaluation_page');
    expect(api.calls.single.$2, {
      'p_branch': 7,
      'p_search': '',
      'p_filter': null,
      'p_sort': RevaluationSort.values.first.name,
      'p_ascending': false,
      'p_page': 2,
      'p_limit': 25,
    });
  });
}
