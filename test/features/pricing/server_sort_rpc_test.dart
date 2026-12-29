import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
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
    return ApiSuccess(
      fromJsonList!([
        {'id': 9, 'name': 'B', 'total_count': 27},
        {'id': 2, 'name': 'A', 'total_count': 27},
      ]),
    );
  }
}

void main() {
  test('pricing sort is applied by the server before pagination', () async {
    final api = _Api();
    final remote = PricingRemoteDataSourceImpl(api);
    for (final sort in PriceRuleSort.values) {
      final result = await remote.getPriceRules(
        PriceRuleQuery(
          sort: sort,
          ascending: false,
          page: 2,
          pageSize: 10,
          status: PriceRuleStatusFilter.active,
          priceListId: 5,
          search: ' abc ',
        ),
      );
      expect(api.calls.last.$1, '/rest/v1/rpc/list_pricing_rules_sorted');
      expect(api.calls.last.$2, {
        'p_status': 'active',
        'p_price_list_id': 5,
        'p_search': 'abc',
        'p_limit': 10,
        'p_offset': 10,
        'p_sort': sort.name,
        'p_ascending': false,
      });
      final page = result.when(
        success: (value) => value,
        failure: (error) => throw error,
      );
      expect(page.items.map((r) => r.json['id']), [9, 2]);
      expect(page.totalCount, 27);
    }
    await remote.getPriceRules(const PriceRuleQuery());
    expect((api.calls.last.$2 as Map)['p_sort'], isNull);
  });
}
