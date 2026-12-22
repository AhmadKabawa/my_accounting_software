import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/shared/data/allowed_price_lists_remote.dart';

class _Api extends Fake implements IApiClient {
  int calls = 0;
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
    calls++;
    expect(path.toStringPath(), '/rest/v1/rpc/get_allowed_price_lists');
    expect(data, {'p_branch': 7, 'p_terminal': null, 'p_customer': null});
    return ApiSuccess(
      fromJsonList!([
        {
          'price_list_id': 4,
          'code': 'A',
          'name': 'Retail',
          'currency_id': 2,
          'is_default': true,
        },
      ]),
    );
  }
}

void main() {
  test(
    'allowed lists use the remote branch-scoped contract exactly once',
    () async {
      final api = _Api();
      final result = await AllowedPriceListsRemote(api).load(branchId: 7);
      expect(api.calls, 1);
      result.fold((_) => fail('Expected allowed list'), (rows) {
        expect(rows.single.id, 4);
        expect(rows.single.currencyId, 2);
      });
    },
  );
}
