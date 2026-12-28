import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/data/price_alerts_repository_impl.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';

class _Api implements IApiClient {
  String? errorCode;
  Map<String, dynamic>? request;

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
    expect(path.path, '/rest/v1/rpc/get_price_alerts_by_product');
    request = data as Map<String, dynamic>;
    if (errorCode case final code?) {
      return ApiFailure(ApiException.conflict(errorCode: code));
    }
    return ApiSuccess(fromJson!({
      'total_count': 21,
      'all_count': 23,
      'type_counts': {'LOW_MARGIN': 21},
      'base_currency_code': 'USD',
      'items': [
        {
          'product_id': '12', 'product_name': 'Shirt', 'variant_count': 1,
          'alerts': [
            {
              'variant_id': '99', 'sku': 'S-M', 'alert_type': 'LOW_MARGIN',
              'effective_price': '10.1234',
            },
          ],
        },
      ],
    }));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('alert paging sends the existing filters and maps the typed page', () async {
    final api = _Api();
    final repository = PriceAlertsRepositoryImpl(api);
    final result = await repository.readPage(
      priceListId: 7, type: 'LOW_MARGIN', search: 'shirt', offset: 20, limit: 20,
    );
    expect(api.request, {
      'p_price_list_id': 7, 'p_alert_type': 'LOW_MARGIN', 'p_search': 'shirt',
      'p_offset': 20, 'p_limit': 20,
    });
    final page = result.getOrElse(() => throw StateError('read failed'));
    expect((page.totalCount, page.allCount, page.baseCurrencyCode), (21, 23, 'USD'));
    expect(page.typeCounts, {'LOW_MARGIN': 21});
    expect(page.items.single.variantIds, {99});
    expect(page.items.single.alerts.single.effectivePrice, '10.1234');
  });

  test('alert permission errors retain the shared translation key', () async {
    final repository = PriceAlertsRepositoryImpl(_Api()..errorCode = 'ERP16');
    final result = await repository.readPage(
      priceListId: 7, type: null, search: '', offset: 0, limit: 20,
    );
    expect(result.fold((f) => f.messageKey, (_) => null),
        PricingRuleFailureKeys.rulePermissionDenied);
  });
}
