import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/barcode_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';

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
    if (fromJsonList == null) {
      throw StateError('Batch owner RPC must parse its result rows');
    }
    return ApiSuccess<T>(fromJsonList(rows));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('findOwner uses the authenticated batch owner RPC', () async {
    final api = _ApiClient([
      {
        'barcode': '012345678905',
        'barcode_id': 12,
        'variant_id': 8,
        'product_id': 3,
        'sku': 'SKU-8',
        'is_active': true,
      },
    ]);
    final source = ProductBarcodesRemoteDataSourceImpl(api);

    final result = await source.findOwner('012345678905');

    expect(result, isA<ApiSuccess>());
    final owner = (result as ApiSuccess).data;
    expect(owner?.barcodeId, 12);
    expect(owner?.variantId, 8);
    expect(owner?.productId, 3);
    expect(owner?.sku, 'SKU-8');
    expect(owner?.isActive, isTrue);
    expect(api.endpoint, ProductBarcodeEndpoints.ownerPreflight);
    expect(api.data, {
      'p_barcodes': ['012345678905'],
    });
    expect(api.requiresAuth, isTrue);
  });

  test(
    'findOwners deduplicates and resolves a barcode batch in one RPC',
    () async {
      final api = _ApiClient([
        {
          'barcode': 'A-100',
          'barcode_id': 21,
          'variant_id': 8,
          'product_id': 3,
          'sku': 'SKU-8',
          'is_active': true,
        },
        {
          'barcode': 'B-200',
          'barcode_id': 22,
          'variant_id': 9,
          'product_id': 4,
          'sku': 'SKU-9',
          'is_active': false,
        },
      ]);
      final source = ProductBarcodesRemoteDataSourceImpl(api);

      final result = await source.findOwners(['A-100', 'B-200', 'A-100']);

      expect(result, isA<ApiSuccess<Map<String, BarcodeOwner>>>());
      final owners = (result as ApiSuccess<Map<String, BarcodeOwner>>).data;
      expect(owners.keys.toSet(), {'A-100', 'B-200'});
      expect(owners['A-100']?.sku, 'SKU-8');
      expect(owners['B-200']?.isActive, isFalse);
      expect(api.data, {
        'p_barcodes': ['A-100', 'B-200'],
      });
    },
  );

  test('findOwner returns null for an empty or unknown barcode', () async {
    final api = _ApiClient(const []);
    final source = ProductBarcodesRemoteDataSourceImpl(api);

    final empty = await source.findOwner('  ');
    expect((empty as ApiSuccess).data, isNull);
    expect(api.endpoint, isNull);

    final missing = await source.findOwner('MISSING');
    expect((missing as ApiSuccess).data, isNull);
    expect(api.endpoint, ProductBarcodeEndpoints.ownerPreflight);
    expect(api.data, {
      'p_barcodes': ['MISSING'],
    });
  });
}
