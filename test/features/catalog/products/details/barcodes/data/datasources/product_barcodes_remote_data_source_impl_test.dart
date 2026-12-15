import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/barcode_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';

class _Request {
  const _Request(this.endpoint, this.query);
  final AppEndpoint endpoint;
  final Map<String, dynamic>? query;
}

class _ApiClient implements IApiClient {
  _ApiClient(this.responses);

  final List<ApiResult<List<Map<String, dynamic>>>> responses;
  final requests = <_Request>[];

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
    requests.add(_Request(path, queryParameters));
    return responses.removeAt(0) as ApiResult<T>;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('findOwner resolves barcode and variant through the view', () async {
    final api = _ApiClient([
      const ApiSuccess([
        {'id': 12, 'variant_id': 8, 'is_active': true, 'source': 'factory'},
      ]),
      const ApiSuccess([
        {'variant_id': 8, 'product_id': 3, 'sku': 'SKU-8'},
      ]),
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
    expect(api.requests, hasLength(2));
    expect(api.requests.first.endpoint, ProductBarcodeEndpoints.barcodes);
    expect(api.requests.first.query?['barcode'], 'eq."012345678905"');
    expect(api.requests.first.query?['limit'], '1');
    expect(api.requests.last.endpoint, ProductBarcodeEndpoints.variants);
  });

  test('findOwner falls back to product_variants when view omits product_id', () async {
    final api = _ApiClient([
      const ApiSuccess([
        {'id': 12, 'variant_id': 8, 'is_active': false, 'source': 'factory'},
      ]),
      const ApiSuccess([
        {'variant_id': 8, 'sku': 'SKU-8'},
      ]),
      const ApiSuccess([
        {'id': 8, 'product_id': 3, 'sku': 'SKU-8'},
      ]),
    ]);
    final source = ProductBarcodesRemoteDataSourceImpl(api);

    final result = await source.findOwner('012345678905');

    expect((result as ApiSuccess).data?.productId, 3);
    expect(api.requests, hasLength(3));
    expect(api.requests.last.endpoint, ProductBarcodeEndpoints.productVariants);
  });

  test('findOwner returns null when barcode does not exist', () async {
    final api = _ApiClient([const ApiSuccess([])]);
    final source = ProductBarcodesRemoteDataSourceImpl(api);

    final result = await source.findOwner('MISSING');

    expect((result as ApiSuccess).data, isNull);
    expect(api.requests, hasLength(1));
  });
}
