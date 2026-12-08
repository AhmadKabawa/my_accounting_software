import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import '../../../support/fake_catalog_api_client.dart';

class _BarcodeApi extends FakeCatalogApiClient {
  final variantRows = <Map<String, dynamic>>[
    {'id': 5, 'sku': 'MODEL-RED'},
  ];
  final barcodeRows = <Map<String, dynamic>>[
    {
      'id': 71,
      'variant_id': 5,
      'barcode': 'factory-123',
      'barcode_type': 'EAN13',
      'source': 'factory',
      'is_primary': true,
      'is_active': true,
    },
    {
      'id': 72,
      'variant_id': 5,
      'barcode': 'owner-456',
      'barcode_type': 'EAN13',
      'source': 'internal',
      'is_primary': false,
      'is_active': true,
    },
  ];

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
    final pathValue = path.toStringPath();
    requests.add(
      CatalogApiRequest(
        method: 'GET',
        path: pathValue,
        query: Map<String, dynamic>.of(queryParameters ?? {}),
      ),
    );
    final rows = pathValue.endsWith('/product_variants')
        ? variantRows
        : barcodeRows;
    if (fromJsonList == null) {
      throw StateError('A list parser is required for barcode loading.');
    }
    return ApiSuccess<T>(fromJsonList(rows));
  }
}

void main() {
  test(
    'factory and owner barcodes resolve through the same product variant',
    () async {
      final api = _BarcodeApi();
      final section = ProductBarcodesSection(productId: 91, api: api);

      await section.load();

      expect(api.requests.first.path, '/rest/v1/product_variants');
      expect(api.requests.first.query['product_id'], 'eq.91');
      expect(api.requests.last.path, '/rest/v1/barcodes');
      expect(api.requests.last.query['variant_id'], 'in.(5)');
      expect(section.entries, hasLength(2));
      expect(section.entries.map((entry) => entry.variantId), everyElement(5));
      expect(section.entries.map((entry) => entry.source), [
        'factory',
        'internal',
      ]);
    },
  );

  test('empty state returns when the product has no variants', () async {
    final api = _BarcodeApi()..variantRows.clear();
    final section = ProductBarcodesSection(productId: 91, api: api);

    await section.load();

    expect(section.variants, isEmpty);
    expect(section.entries, isEmpty);
    expect(section.loading, isFalse);
    expect(api.requests, hasLength(1));
  });

  test('duplicate barcode is blocked across the product', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      api: _BarcodeApi(),
    );
    await section.load();

    expect(
      section.addFactoryBarcode(variantId: 5, barcode: ' factory-123 '),
      isFalse,
    );
    expect(section.entries, hasLength(2));
    expect(section.validate(), isEmpty);
  });

  test('internal barcode generation is unique per variant', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      api: _BarcodeApi(),
    );
    await section.load();

    expect(section.requestInternalBarcode(variantId: 5), isFalse);
    final rows = section.buildPayload()['barcodes'] as List;
    expect(rows, hasLength(2));
    expect(
      rows.cast<Map<String, Object?>>().every(
        (row) => row['variant_id'] == 5,
      ),
      isTrue,
    );
  });
}
