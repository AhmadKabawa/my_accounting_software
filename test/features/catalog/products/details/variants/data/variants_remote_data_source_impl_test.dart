import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_remote_data_source_impl.dart';

class _ApiClient implements IApiClient {
  _ApiClient(this.response);
  final ApiResult<List<String>> response;
  final requests = <({AppEndpoint endpoint, Map<String, dynamic>? query, bool auth})>[];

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
    requests.add((endpoint: path, query: queryParameters, auth: requiresAuth));
    if (fromJsonList != null && response is ApiSuccess<List<String>>) {
      final rows = (response as ApiSuccess<List<String>>).data
          .map((sku) => <String, dynamic>{'sku': sku})
          .toList();
      return ApiSuccess(fromJsonList(rows)) as ApiResult<T>;
    }
    return response as ApiResult<T>;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('findExistingSkus batches values in one authenticated PostgREST GET', () async {
    final api = _ApiClient(const ApiSuccess(['SKU-1', 'SKU-3']));
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.findExistingSkus(['SKU-1', 'SKU-2', 'SKU-3']);

    expect((result as ApiSuccess<List<String>>).data, ['SKU-1', 'SKU-3']);
    expect(api.requests, hasLength(1));
    expect(api.requests.single.endpoint, VariantsEndpoints.productVariants);
    expect(api.requests.single.auth, isTrue);
    expect(api.requests.single.query, {
      'select': 'sku',
      'sku': 'in.("SKU-1","SKU-2","SKU-3")',
    });
  });

  test('findExistingSkus skips the request for an empty batch', () async {
    final api = _ApiClient(const ApiSuccess([]));
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.findExistingSkus([]);

    expect((result as ApiSuccess<List<String>>).data, isEmpty);
    expect(api.requests, isEmpty);
  });
}
