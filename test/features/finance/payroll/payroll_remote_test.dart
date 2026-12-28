import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll_query.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api extends Fake implements IApiClient {
  _Api(this.code);
  final String code;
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
    final endpoint = path.toStringPath();
    calls.add((endpoint, data as Object?));
    if (endpoint.endsWith('/get_payroll_month_page')) {
      return ApiFailure(ApiException.notFound(errorCode: code));
    }
    return ApiSuccess(fromJson!({
      'month': '2026-12-01',
      'business_date': '2026-12-28',
      'employees': [],
      'advances': [],
      'accounts': [],
      'currencies': [],
    }));
  }
}

void main() {
  test('an ordinary not-found error cannot switch payroll read contracts', () async {
    final api = _Api('PGRST116');
    final result = await PayrollRemote(api).page(4, const PayrollQuery(employee: 7));
    expect(result, isA<ApiFailure<PayrollData>>());
    expect(api.calls.map((call) => call.$1), ['/rest/v1/rpc/get_payroll_month_page']);
  });

  test('an undeployed paged RPC preserves the scoped legacy month read', () async {
    final api = _Api('PGRST202');
    final result = await PayrollRemote(api).page(4, PayrollQuery(month: DateTime(2026, 12)));
    expect(result, isA<ApiSuccess<PayrollData>>());
    expect(api.calls.last.$1, '/rest/v1/rpc/get_payroll');
    expect(api.calls.last.$2, {'p_branch': 4, 'p_month': '2026-12-01'});
    expect(api.calls, hasLength(2));
  });
}
