import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/data/variants_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_record.dart';

class _ApiClient implements IApiClient {
  _ApiClient(
    this.response, {
    this.variantRows = const [],
    this.usageRows = const [],
  });

  final Object response;
  final List<Map<String, dynamic>> variantRows;
  final List<Map<String, dynamic>> usageRows;
  AppEndpoint? endpoint;
  Object? data;
  bool? requiresAuth;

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
    endpoint = path;
    if (fromJsonList == null) throw StateError('Expected variant rows');
    return ApiSuccess<T>(fromJsonList(variantRows));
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
    endpoint = path;
    this.data = data;
    this.requiresAuth = requiresAuth;
    if (fromJsonList != null) {
      final rows = path == VariantsEndpoints.usageStatus
          ? usageRows
          : response as List<dynamic>;
      return ApiSuccess<T>(fromJsonList(rows));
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
  test(
    'reserves generated SKU candidates through authenticated batch RPC',
    () async {
      final api = _ApiClient([
        {'base_sku': 'TS01-C1-S', 'reserved_sku': 'TS01-C1-S'},
        {'base_sku': 'TS01-C2-M', 'reserved_sku': 'TS01-C2-M-2'},
      ]);
      final source = VariantsRemoteDataSourceImpl(api);

      final result = await source.reserveVariantSkus([
        'TS01-C1-S',
        'TS01-C2-M',
      ]);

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
    },
  );

  test(
    'load uses usage status to unlock only verified safe variants',
    () async {
      final api = _ApiClient(
        const [],
        variantRows: [
          {'id': 91, 'sku': 'SAFE-91', 'is_active': true, 'is_default': false},
          {
            'id': 92,
            'sku': 'PROTECTED-92',
            'is_active': true,
            'is_default': false,
          },
        ],
        usageRows: [
          {'variant_id': 91, 'is_protected': false},
          {'variant_id': 92, 'is_protected': true},
        ],
      );
      final source = VariantsRemoteDataSourceImpl(api);

      final result = await source.load(7);

      expect(result, isA<ApiSuccess<List<ProductVariantRecord>>>());
      final records = (result as ApiSuccess<List<ProductVariantRecord>>).data;
      expect(records.map((record) => record.isProtected), [false, true]);
      expect(api.endpoint, same(VariantsEndpoints.usageStatus));
      expect(api.data, {'p_product_id': 7});
      expect(api.requiresAuth, isTrue);
    },
  );

  test('empty SKU reservation batch does not issue an RPC', () async {
    final api = _ApiClient(const []);
    final source = VariantsRemoteDataSourceImpl(api);

    final result = await source.reserveVariantSkus(const []);

    expect(result, isA<ApiSuccess<List<String>>>());
    expect((result as ApiSuccess<List<String>>).data, isEmpty);
    expect(api.endpoint, isNull);
  });
}
