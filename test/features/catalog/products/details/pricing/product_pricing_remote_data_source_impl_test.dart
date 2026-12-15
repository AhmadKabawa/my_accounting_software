import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _PricingApiClient extends Fake implements IApiClient {
  AppEndpoint? requestedPath;
  Map<String, dynamic>? requestedQueryParameters;
  Map<String, dynamic>? requestedData;

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    requestedPath = path;
    requestedQueryParameters = queryParameters;
    return ApiSuccess<T>(fromJsonList!([]));
  }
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
    requestedPath = path;
    requestedData = Map<String, dynamic>.from(data as Map);
    final rows = path == ProductPricingEndpoints.getProductPricingDetail
        ? [{'variant_id': 10, 'original_amount': '125.00', 'original_currency_id': 2, 'entry_source': 'manual', 'fixed_non_base': true}]
        : path == ProductPricingEndpoints.getProductPriceAlerts
            ? [{'price_list_id': 4, 'variant_id': 10, 'alert_type': 'BELOW_COST', 'status': 'OK', 'effective_price': '8.00'}]
            : [{'updated_count': 1}];
    return ApiSuccess<T>(fromJsonList!(rows));
  }
}

void main() {
  test('manual price RPC always sends the selected display-list currency explicitly', () async {
    final api = _PricingApiClient();

    await ProductPricingRemoteDataSourceImpl(api).setVariantsPrice([10], 4, '12.50', 2);

    expect(api.requestedPath, ProductPricingEndpoints.setVariantsPrice);
    expect(api.requestedData, containsPair('p_variant_ids', [10]));
    expect(api.requestedData, containsPair('p_price_list_id', 4));
    expect(api.requestedData, containsPair('p_amount', '12.50'));
    expect(api.requestedData, containsPair('p_currency_id', 2));
    expect(api.requestedData, containsPair('p_reason', null));
    expect(api.requestedData, containsPair('p_price_source', 'manual'));
  });


  test('manual price RPC sends selected base and non-base currency ids explicitly', () async {
    for (final selectedCurrencyId in [1, 2]) {
      final api = _PricingApiClient();
      await ProductPricingRemoteDataSourceImpl(api).setVariantsPrice([10], 4, '10.00', selectedCurrencyId);
      expect(api.requestedData, containsPair('p_currency_id', selectedCurrencyId));
      expect(api.requestedData!.containsKey('currency_id'), isFalse);
    }
  });

  test('product pricing detail maps original currency and fixed non-base fields', () async {
    final api = _PricingApiClient();

    final result = await ProductPricingRemoteDataSourceImpl(api).getProductPricingDetail(7, 4);

    expect(api.requestedPath, ProductPricingEndpoints.getProductPricingDetail);
    expect(api.requestedData, containsPair('p_product_id', 7));
    expect(api.requestedData, containsPair('p_price_list_id', 4));
    expect(result, isA<ApiSuccess<List<ProductPricingDetailModel>>>());
    final row = (result as ApiSuccess<List<ProductPricingDetailModel>>).data.single.toEntity();
    expect(row.originalAmount, '125.00');
    expect(row.originalCurrencyId, 2);
    expect(row.entrySource, 'manual');
    expect(row.fixedNonBase, isTrue);
  });

  test('product price alerts use the product-scoped RPC and map alert rows', () async {
    final api = _PricingApiClient();
    final result = await ProductPricingRemoteDataSourceImpl(api).getProductPriceAlerts(7, 4);
    expect(api.requestedPath, ProductPricingEndpoints.getProductPriceAlerts);
    expect(api.requestedData, containsPair('p_product_id', 7));
    expect(api.requestedData, containsPair('p_price_list_id', 4));
    final row = (result as ApiSuccess<List<ProductPriceAlertModel>>).data.single.toEntity();
    expect(row.variantId, 10);
    expect(row.alertType, 'BELOW_COST');
    expect(row.effectivePrice, '8.00');
  });

  test('active product price lists exclude merged lists at the API boundary', () async {
    final api = _PricingApiClient();

    final result = await ProductPricingRemoteDataSourceImpl(api).getActivePriceLists();

    expect(result, isA<ApiSuccess>());
    expect(api.requestedPath, ProductPricingEndpoints.priceLists);
    expect(api.requestedQueryParameters, containsPair('is_active', 'eq.true'));
    expect(api.requestedQueryParameters, containsPair('merged_into_id', 'is.null'));
  });
}
