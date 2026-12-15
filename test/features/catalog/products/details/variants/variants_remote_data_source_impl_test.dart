import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_remote_data_source_impl.dart';

class _ApiClient implements IApiClient {
  _ApiClient(this.response);

  final Object response;
  AppEndpoint? endpoint;
  Object? data;
  bool? requiresAuth;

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
    endpoint = path;
    this.data = data;
    this.requiresAuth = requiresAuth;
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

void main() {
  test('reserves generated SKU candidates through authenticated batch RPC', () async {
    final api = _ApiClient([
      {'base_sku': 'TS01-C1-S', 'reserved_sku': 'TS01-C1-S'},
      {'base_sku': 'TS01-C2-M', 'reserved_sku': 'TS01-C2-M-2'},
    ]);
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.reserveVariantSkus(['TS01-C1-S', 'TS01-C2-M']);

    expect(result, isA<ApiSuccess<List<String>>>());
    expect((result as ApiSuccess<List<String>>).data, [
      'TS01-C1-S',
      'TS01-C2-M-2',
    ]);
    expect(api.endpoint, same(VariantsEndpoints.reserveVariantSkus));
    expect(api.data, {
      'p_base_skus': ['TS01-C1-S', 'TS01-C2-M'],
    });
    expect(api.requiresAuth, isTrue);
  });

  test('empty SKU reservation batch does not issue an RPC', () async {
    final api = _ApiClient(const []);
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.reserveVariantSkus(const []);

    expect(result, isA<ApiSuccess<List<String>>>());
    expect((result as ApiSuccess<List<String>>).data, isEmpty);
    expect(api.endpoint, isNull);
  });
}
