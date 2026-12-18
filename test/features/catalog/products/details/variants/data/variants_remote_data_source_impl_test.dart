import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_remote_data_source_impl.dart';

class _ApiClient implements IApiClient {
  _ApiClient(this.rows);

  final List<Map<String, dynamic>> rows;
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
    if (fromJsonList == null) throw StateError('Expected reservation rows');
    return ApiSuccess<T>(fromJsonList(rows));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('reserveVariantSkus uses one authenticated atomic RPC', () async {
    final api = _ApiClient([
      {'base_sku': 'SKU-1', 'reserved_sku': 'SKU-1'},
      {'base_sku': 'SKU-1', 'reserved_sku': 'SKU-1-2'},
    ]);
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.reserveVariantSkus(['SKU-1', 'SKU-1']);

    expect(result, isA<ApiSuccess<List<String>>>());
    expect((result as ApiSuccess<List<String>>).data, ['SKU-1', 'SKU-1-2']);
    expect(api.endpoint, same(VariantsEndpoints.reserveVariantSkus));
    expect(api.data, {
      'p_base_skus': ['SKU-1', 'SKU-1'],
    });
    expect(api.requiresAuth, isTrue);
  });

  test('empty reservation does not call the backend', () async {
    final api = _ApiClient(const []);
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.reserveVariantSkus(const []);

    expect((result as ApiSuccess<List<String>>).data, isEmpty);
    expect(api.endpoint, isNull);
  });
}
