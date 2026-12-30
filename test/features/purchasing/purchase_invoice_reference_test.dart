import 'package:dio/dio.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_reference_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoice_reference_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/purchase_invoice_reference_endpoints.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoice_reference_repository_impl.dart';

class _ReferenceApi extends Fake implements IApiClient {
  final requests = <AppEndpoint>[];
  final filters = <Map<String, Object?>?>[];
  int? requestedPage;
  int? requestedLimit;
  bool barcodeExists = true;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, Object?>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.supabase,
    int page = 1,
    int limit = 25,
  }) async {
    requests.add(path);
    filters.add(queryParameters);
    requestedPage = page;
    requestedLimit = limit;
    final row = path == PurchaseInvoiceReferenceEndpoints.products
        ? <String, Object?>{
            'id': 17,
            'name': 'Coat',
            'product_images': [
              {'is_primary': false, 'image_url': 'https://example.org/other'},
              {'is_primary': true, 'image_url': 'https://example.org/coat'},
            ],
          }
        : path == PurchaseInvoiceReferenceEndpoints.warehouses
        ? <String, Object?>{
            'id': 3,
            'code': 'WH',
            'name': 'Warehouse',
            'warehouse_type': 'GENERAL',
            'branch_id': 1,
          }
        : <String, Object?>{
            'id': 1,
            'party_id': 4,
            'company_name': 'Supplier',
            'default_currency_id': 2,
            'payment_terms_days': null,
          };
    return ApiSuccess(
      PaginatedResult(
        items: [fromJson(row)],
        totalCount: 26,
        currentPage: page,
        totalPages: 2,
      ),
    );
  }

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, Object?>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    requests.add(path);
    filters.add(queryParameters);
    final rows = path == PurchaseInvoiceReferenceEndpoints.barcodes
        ? [
            if (barcodeExists) {'variant_id': 7},
          ]
        : [
            {
              'variant_id': 7,
              'product_id': 2,
              'sku': 'SKU7',
              'variant_name': 'Blue / S',
              'product_color_id': 3,
              'color_name': 'Blue',
              'size_id': 4,
              'size_name': 'S',
            },
          ];
    return ApiSuccess(fromJsonList!(rows));
  }

}

void main() {
  test('catalog reads photos without dropping products lacking media', () async {
    final api = _ReferenceApi();
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.products(
      search: 'Coat', page: 2, brandIds: {7}, typeIds: {8},
    );
    final page = result.fold((_) => fail('Expected products'), (p) => p);
    expect(page.items.single.imageUrl, 'https://example.org/coat');
    expect(api.requestedPage, 2);
    final query = api.filters.single!;
    expect(query['select'], contains('product_images(image_url,is_primary)'));
    expect(query['product_images.is_primary'], 'eq.true');
    expect(query['brand_id'], 'in.(7)');
    expect(query['product_type_id'], 'in.(8)');
    for (final images in [
      null,
      [],
      [{'is_primary': true, 'image_url': '../invalid'}],
    ]) {
      final product = PurchaseInvoiceReferenceModels.product({
        'id': 3, 'name': 'Bag', 'product_images': images,
      });
      expect(product.imageUrl, isNull);
    }
  });

  test('empty warehouse permission scope makes no API request', () async {
    final api = _ReferenceApi();
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.warehouses(
      allowedIds: const {},
      page: 1,
      search: '',
    );
    final value = result.fold((_) => fail('Expected empty success'), (p) => p);
    expect(value.items, isEmpty);
    expect(api.requests, isEmpty);
  });

  test('warehouse options are filtered and paged on server', () async {
    final api = _ReferenceApi();
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.warehouses(
      allowedIds: {3, 7},
      page: 2,
      search: 'WH',
    );
    final value = result.fold((_) => fail('Expected page'), (p) => p);
    expect(value.items.single.id, 3);
    expect(api.requestedPage, 2);
    expect(api.requestedLimit, 25);
    expect(api.filters.single?['id'], 'in.(3,7)');
    expect(api.filters.single?['is_active'], 'eq.true');
    expect(
      api.filters.single?['warehouse_type'],
      'in.(GENERAL,SHOP_FLOOR,CENTRAL)',
    );
  });

  test('barcode lookup checks active barcode then active variant', () async {
    final api = _ReferenceApi();
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.variantForBarcode('1234');
    final value = result.fold((_) => fail('Expected variant'), (v) => v);
    expect(value.id, 7);
    expect(value.colorName, 'Blue');
    expect(value.sizeName, 'S');
    expect(api.requests, [
      PurchaseInvoiceReferenceEndpoints.barcodes,
      PurchaseInvoiceReferenceEndpoints.variants,
    ]);
    expect(api.filters.first?['is_active'], 'eq.true');
    expect(api.filters.last?['is_active'], 'eq.true');
    expect(api.filters.last?['variant_id'], 'eq.7');
  });

  test('missing barcode does not make a variant request', () async {
    final api = _ReferenceApi()..barcodeExists = false;
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.variantForBarcode('unknown');
    expect(result.isLeft(), isTrue);
    expect(api.requests, [PurchaseInvoiceReferenceEndpoints.barcodes]);
  });

  test('nullable supplier terms are preserved', () async {
    final api = _ReferenceApi();
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.suppliers(search: 'Sup%', page: 1);
    final value = result.fold((_) => fail('Expected supplier'), (p) => p);
    expect(value.items.single.paymentTermsDays, isNull);
    expect(value.items.single.defaultCurrencyId, 2);
    expect(api.filters.single?['is_active'], 'eq.true');
  });

  test('supplier history lookup includes inactive supplier roles', () async {
    final api = _ReferenceApi();
    final repository = PurchaseInvoiceReferenceRepositoryImpl(
      PurchaseInvoiceReferenceRemoteDataSource(api),
    );
    final result = await repository.suppliers(
      search: 'Old supplier',
      page: 1,
      includeInactive: true,
    );
    final value = result.fold((_) => fail('Expected supplier'), (p) => p);

    expect(value.items.single.name, 'Supplier');
    expect(api.filters.single?.containsKey('is_active'), isFalse);
  });
}
