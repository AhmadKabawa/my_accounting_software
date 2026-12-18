import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';

class _ApiClient implements IApiClient {
  _ApiClient(this.response);

  final Object response;
  final requests = <({AppEndpoint endpoint, Object? data, bool auth})>[];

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
    requests.add((endpoint: path, data: data, auth: requiresAuth));
    if (fromJsonList != null) {
      return ApiSuccess<T>(fromJsonList(response as List<dynamic>));
    }
    if (fromJson != null) {
      return ApiSuccess<T>(fromJson(response as Map<String, dynamic>));
    }
    return ApiSuccess<T>(response as T);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _detail() => {
  'rule': {
    'id': 7,
    'name': 'Shoes markup',
    'code': 'SHOES-MARKUP',
    'status': 'active',
    'priority': 12,
    'is_forced': false,
    'is_system': false,
    'valid_from': '2026-12-01T00:00:00Z',
    'valid_to': null,
    'notes': 'Seasonal',
  },
  'lines': [
    {
      'id': 11,
      'price_list_id': 2,
      'price_list_code': 'RETAIL',
      'price_list_name': 'Retail',
      'calculation_method': 'markup',
      'percentage': 25,
      'cost_basis': 'last_purchase',
      'rounding_increment': 100,
      'is_active': true,
    },
  ],
  'targets': [
    {
      'id': 19,
      'target_type': 'product',
      'target_id': 41,
      'target_name': 'Trail shoe',
      'is_active': true,
    },
  ],
};

void main() {
  test(
    'list uses one authenticated RPC and parses complete lines and targets',
    () async {
      final api = _ApiClient([_detail()]);
      final source = PricingRulesRemoteDataSourceImpl(api);

      final result = await source.list();

      final rule = (result as ApiSuccess<List<PricingRule>>).data.single;
      expect(api.requests, hasLength(1));
      expect(
        api.requests.single.endpoint,
        same(PricingRulesEndpoints.listDetails),
      );
      expect(api.requests.single.auth, isTrue);
      expect((api.requests.single.data as Map)['p_limit'], 500);
      expect(rule.id, 7);
      expect(rule.lines.single.priceListName, 'Retail');
      expect(rule.targets.single.targetName, 'Trail shoe');
      expect(rule.validFrom, DateTime.parse('2026-12-01T00:00:00Z'));
    },
  );

  test(
    'save sends complete multi-line and multi-target draft contract',
    () async {
      final api = _ApiClient(_detail());
      final source = PricingRulesRemoteDataSourceImpl(api);
      final draft = PricingRuleDraft(
        name: 'Shoes markup',
        code: 'SHOES-MARKUP',
        status: 'active',
        priority: 12,
        isForced: false,
        lines: const [
          PricingRuleLine(
            priceListId: 2,
            priceListName: 'Retail',
            calculationMethod: 'markup',
            percentage: 25,
            costBasis: 'last_purchase',
            roundingIncrement: 100,
          ),
        ],
        targets: const [
          PricingRuleTarget(
            targetType: 'product',
            targetId: 41,
            targetName: 'Trail shoe',
          ),
        ],
      );

      final result = await source.save(draft);

      expect((result as ApiSuccess<PricingRule>).data.id, 7);
      expect(api.requests.single.endpoint, same(PricingRulesEndpoints.save));
      final body = api.requests.single.data as Map<String, dynamic>;
      final payload = body['p_rule'] as Map<String, dynamic>;
      expect(payload['lines'], hasLength(1));
      expect(payload['targets'], [
        {'target_type': 'product', 'target_id': 41},
      ]);
      expect((payload['lines'] as List).single['price_list_id'], 2);
    },
  );

  test('status and delete use their dedicated authenticated RPCs', () async {
    final api = _ApiClient(_detail());
    final source = PricingRulesRemoteDataSourceImpl(api);

    await source.setStatus(7, 'disabled');
    expect(api.requests.single.endpoint, same(PricingRulesEndpoints.setStatus));
    expect(api.requests.single.data, {'p_rule_id': 7, 'p_status': 'disabled'});

    final deleteApi = _ApiClient({'deleted': true, 'rule_id': 7});
    final deleteSource = PricingRulesRemoteDataSourceImpl(deleteApi);
    final deleted = await deleteSource.delete(7);

    expect(deleted, isA<ApiSuccess<Map<String, dynamic>>>());
    expect(
      deleteApi.requests.single.endpoint,
      same(PricingRulesEndpoints.delete),
    );
    expect(deleteApi.requests.single.data, {'p_rule_id': 7});
  });
}
