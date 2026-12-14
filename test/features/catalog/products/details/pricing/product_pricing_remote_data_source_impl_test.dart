import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _PricingApiClient extends Fake implements IApiClient {
  AppEndpoint? requestedPath;
  Map<String, dynamic>? requestedQueryParameters;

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
}

void main() {
  test('active product price lists exclude merged lists at the API boundary', () async {
    final api = _PricingApiClient();

    final result = await ProductPricingRemoteDataSourceImpl(api).getActivePriceLists();

    expect(result, isA<ApiSuccess>());
    expect(api.requestedPath, ProductPricingEndpoints.priceLists);
    expect(api.requestedQueryParameters, containsPair('is_active', 'eq.true'));
    expect(api.requestedQueryParameters, containsPair('merged_into_id', 'is.null'));
  });
}
