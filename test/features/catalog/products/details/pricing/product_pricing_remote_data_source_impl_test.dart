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
    return ApiSuccess<T>(fromJsonList!([{'updated_count': 1}]));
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

  test('active product price lists exclude merged lists at the API boundary', () async {
    final api = _PricingApiClient();

    final result = await ProductPricingRemoteDataSourceImpl(api).getActivePriceLists();

    expect(result, isA<ApiSuccess>());
    expect(api.requestedPath, ProductPricingEndpoints.priceLists);
    expect(api.requestedQueryParameters, containsPair('is_active', 'eq.true'));
    expect(api.requestedQueryParameters, containsPair('merged_into_id', 'is.null'));
  });
}
