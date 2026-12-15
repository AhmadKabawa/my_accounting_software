import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import '../../../support/fake_catalog_api_client.dart';

class _BarcodeApi extends FakeCatalogApiClient {
  final variantRows = <Map<String, dynamic>>[
    {
      'variant_id': 5,
      'sku': 'MODEL-RED',
      'product_color_id': 11,
      'color_name': 'Red',
      'size_id': 21,
      'size_name': 'Small',
    },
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
    final rows = pathValue.endsWith('/v_variant_attributes')
        ? variantRows
        : barcodeRows;
    if (fromJsonList == null) {
      throw StateError('A list parser is required for barcode loading.');
    }
    return ApiSuccess<T>(fromJsonList(rows));
  }
}

ProductDefinitionSaveResult _saveResult({
  required Map<String, int> barcodeIds,
  required Map<String, String> generatedBarcodes,
}) => ProductDefinitionSaveResult(
  productId: 91,
  updatedAt: DateTime.utc(2026, 12, 8),
  colorIdMap: const {},
  variantIdMap: const {},
  barcodeIdMap: barcodeIds,
  generatedBarcodeMap: generatedBarcodes,
  productImageIdMap: const {},
  colorImageIdMap: const {},
  appliedSections: const ['barcodes'],
  storageCleanupPaths: const [],
);

void main() {
  test(
    'factory and owner barcodes resolve through the same product variant',
    () async {
      final api = _BarcodeApi();
      final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));

      await section.load();

      expect(api.requests.first.path, '/rest/v1/v_variant_attributes');
      expect(api.requests.first.query['product_id'], 'eq.91');
      expect(section.variants.single.productColorId, 11);
      expect(section.variants.single.colorName, 'Red');
      expect(section.variants.single.sizeId, 21);
      expect(section.variants.single.sizeName, 'Small');
      expect(api.requests.last.path, '/rest/v1/barcodes');
      expect(api.requests.last.query['variant_id'], 'in.(5)');
      expect(section.entries, hasLength(2));
      expect(section.entries.map((entry) => entry.variantId), everyElement(5));
      expect(section.entries.map((entry) => entry.source), [
        'factory',
        'internal',
      ]);
      expect(section.buildPayload()['barcodes'], isEmpty);
    },
  );

  test('inactive variants remain visible but cannot be edited or saved', () async {
    final api = _BarcodeApi()
      ..variantRows.add({
        'variant_id': 6,
        'sku': 'MODEL-OLD',
        'is_active': false,
      })
      ..barcodeRows.add({
        'id': 73,
        'variant_id': 6,
        'barcode': 'inactive-123',
        'barcode_type': 'CODE128',
        'source': 'factory',
        'is_primary': true,
        'is_active': true,
      });
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));
    await section.load();

    expect(section.variants.map((variant) => variant.id), [5, 6]);
    expect(section.activeVariants.map((variant) => variant.id), [5]);
    expect(section.entries.map((entry) => entry.variantId), [5, 5, 6]);
    expect(section.addFactoryBarcode(variantId: 6, barcode: 'inactive-new'), isFalse);
    expect(section.requestInternalBarcode(variantId: 6), isFalse);
    expect(section.deactivate(73, null), isFalse);
    expect(section.buildPayload()['barcodes'], isEmpty);
  });

  test('empty state returns when the product has no variants', () async {
    final api = _BarcodeApi()..variantRows.clear();
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));

    await section.load();

    expect(section.variants, isEmpty);
    expect(section.entries, isEmpty);
    expect(section.loading, isFalse);
    expect(api.requests, hasLength(1));
  });

  test('deactivating the only primary requires a replacement', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(_BarcodeApi()),
      ),
    );
    await section.load();
    expect(section.deactivate(71, null), isTrue);
    expect(section.validate().map((issue) => issue.messageKey),
        contains(ProductBarcodesKeys.primaryRequired));
    expect(section.setPrimary(id: 72, tempId: null), isTrue);
    expect(section.validate(), isEmpty);
  });

  test('duplicate barcode is blocked across the product', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(_BarcodeApi()),
      ),
    );
    await section.load();

    expect(
      section.addFactoryBarcode(variantId: 5, barcode: ' factory-123 '),
      isFalse,
    );
    expect(section.entries, hasLength(2));
    expect(section.validate(), isEmpty);
  });

  test('factory barcode type is preserved in the save payload', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(_BarcodeApi()),
      ),
    );
    await section.load();

    expect(
      section.addFactoryBarcode(
        variantId: 5,
        barcode: 'CODE-128-123',
        barcodeType: 'CODE128',
      ),
      isTrue,
    );
    final rows = section.buildPayload()['barcodes'] as List;
    final row = rows.single as Map<String, Object?>;
    expect(row['barcode'], 'CODE-128-123');
    expect(row['barcode_type'], 'CODE128');
    expect(row['source'], 'factory');
  });

  test('first factory barcode is primary and primary can be changed', () async {
    final api = _BarcodeApi()..barcodeRows.clear();
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));
    await section.load();

    expect(
      section.addFactoryBarcode(variantId: 5, barcode: 'factory-first'),
      isTrue,
    );
    expect(section.entries.single.isPrimary, isTrue);

    expect(
      section.addFactoryBarcode(
        variantId: 5,
        barcode: 'factory-second',
        barcodeType: 'CODE128',
      ),
      isTrue,
    );
    final second = section.entries.last;
    expect(second.isPrimary, isFalse);
    expect(
      section.setPrimary(id: second.id, tempId: second.tempId),
      isTrue,
    );
    expect(
      section.entries.where((entry) => entry.isPrimary).map((entry) => entry.barcode),
      ['factory-second'],
    );
  });

  test(
    'internal barcode generation is unique and uses the B-57 contract',
    () async {
    final api = _BarcodeApi()
      ..barcodeRows.removeWhere((row) => row['source'] == 'internal');
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));
    await section.load();

    expect(section.requestInternalBarcode(variantId: 5), isTrue);
    expect(section.requestInternalBarcode(variantId: 5), isFalse);

    final rows = section.buildPayload()['barcodes'] as List;
    expect(rows, hasLength(1));
    final row = rows.single as Map<String, Object?>;
    expect(row['variant_id'], 5);
    expect(row['source'], 'internal');
    expect(row['generate_internal'], isTrue);
    expect(row.containsKey('barcode'), isFalse);
    expect(row.containsKey('id'), isFalse);
    },
  );

  test(
    'save maps generated barcode while retaining edits made in flight',
    () async {
    final api = _BarcodeApi()
      ..barcodeRows.removeWhere((row) => row['source'] == 'internal');
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));
    await section.load();
    section.requestInternalBarcode(variantId: 5);
    final submitted = section.buildPayload();
    final tempId = section.entries.last.tempId!;

    section.deactivate(null, tempId);
    section.onSaved(
      _saveResult(
        barcodeIds: {tempId: 73},
        generatedBarcodes: {tempId: 'owner-generated-73'},
      ),
      submittedPayload: submitted,
    );

    final saved = section.entries.last;
    expect(saved.id, 73);
    expect(saved.tempId, isNull);
    expect(saved.barcode, 'owner-generated-73');
    expect(saved.isActive, isFalse);
    expect(section.isDirty, isTrue);

    section.discard();
    expect(section.entries.last.isActive, isTrue);
    expect(section.entries.last.barcode, 'owner-generated-73');
    expect(section.isDirty, isFalse);
    },
  );

  test('promoting an existing owner barcode keeps a single primary', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(_BarcodeApi()),
      ),
    );
    await section.load();

    expect(section.useInternalAsPrimary(5), isTrue);

    expect(section.primaryOf(5)!.barcode, 'owner-456');
    expect(section.entries.where((entry) => entry.isPrimary), hasLength(1));
  });

  test('invalid factory check digit blocks saving until corrected', () async {
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(_BarcodeApi()),
      ),
    );
    await section.load();

    expect(
      section.addFactoryBarcode(
        variantId: 5,
        barcode: '4006381333932',
      ),
      isFalse,
    );
    expect(section.hasInvalidFactoryDraft, isTrue);
    expect(section.isDirty, isTrue);
    expect(section.validate(), isNotEmpty);

    expect(
      section.addFactoryBarcode(
        variantId: 5,
        barcode: '4006381333931',
      ),
      isTrue,
    );
    expect(section.hasInvalidFactoryDraft, isFalse);
    expect(section.validate(), isEmpty);
  });

  test('product-wide internal generation targets only variants without a primary', () async {
    final api = _BarcodeApi()..barcodeRows.clear();
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));
    await section.load();
    section.variants = const [
      ProductBarcodeVariant(id: 5, sku: 'MODEL-RED'),
      ProductBarcodeVariant(id: 6, sku: 'MODEL-BLUE'),
    ];
    section.entries = const [
      ProductBarcodeEntry(
        id: 80,
        variantId: 5,
        barcode: 'factory-primary',
        barcodeType: 'CODE128',
        source: 'factory',
        isPrimary: true,
        isActive: true,
      ),
    ];

    expect(section.requestInternalForEmptyVariants(), 1);
    expect(section.primaryOf(5)!.source, 'factory');
    expect(section.primaryOf(6)!.source, 'internal');
    expect(section.primaryOf(6)!.generateInternal, isTrue);
  });

  test('an unsaved primary is dropped when it is replaced', () async {
    final api = _BarcodeApi()..barcodeRows.clear();
    final section = ProductBarcodesSection(productId: 91, repository: ProductBarcodesRepositoryImpl(ProductBarcodesRemoteDataSourceImpl(api)));
    await section.load();

    expect(
      section.setPrimaryFactoryBarcode(variantId: 5, barcode: '111'),
      isTrue,
    );
    expect(
      section.setPrimaryFactoryBarcode(variantId: 5, barcode: '222'),
      isTrue,
    );

    expect(section.entries.map((entry) => entry.barcode), ['222']);
    expect(section.primaryOf(5)!.barcodeType, 'CODE128');
  });
}
