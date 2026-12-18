import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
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
  Map<String, int> variantIds = const {},
}) => ProductDefinitionSaveResult(
  productId: 91,
  updatedAt: DateTime.utc(2026, 12, 8),
  colorIdMap: const {},
  variantIdMap: variantIds,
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
      final section = ProductBarcodesSection(
        productId: 91,
        repository: ProductBarcodesRepositoryImpl(
          ProductBarcodesRemoteDataSourceImpl(api),
        ),
      );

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

  test(
    'inactive variants remain visible but cannot be edited or saved',
    () async {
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
      final section = ProductBarcodesSection(
        productId: 91,
        repository: ProductBarcodesRepositoryImpl(
          ProductBarcodesRemoteDataSourceImpl(api),
        ),
      );
      await section.load();

      expect(section.variants.map((variant) => variant.id), [5, 6]);
      expect(section.activeVariants.map((variant) => variant.id), [5]);
      expect(section.entries.map((entry) => entry.variantId), [5, 5, 6]);
      expect(
        section.addFactoryBarcode(variantId: 6, barcode: 'inactive-new'),
        isFalse,
      );
      expect(section.requestInternalBarcode(variantId: 6), isFalse);
      expect(section.deactivate(73, null), isFalse);
      expect(section.buildPayload()['barcodes'], isEmpty);
    },
  );

  test(
    'barcode drafts attach to a pending variant through variant_temp_id',
    () async {
      final api = _BarcodeApi();
      final hub = ProductPreviewHub();
      final scope = ProductDetailsScope(
        productId: 91,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        previewHub: hub,
      );
      final seen = <ProductPreviewSlice>[];
      final subscription = hub.stream.listen(seen.add);
      final section = ProductBarcodesSection(
        productId: 91,
        repository: ProductBarcodesRepositoryImpl(
          ProductBarcodesRemoteDataSourceImpl(api),
        ),
        previewHub: hub,
        scope: scope,
      );
      await section.load();
      hub.publish(
        VariantsPreviewSlice([
          {
            'key': 'id:5',
            'id': 5,
            'temp_id': null,
            'sku': 'MODEL-RED',
            'variant_name': null,
            'product_color_id': 11,
            'product_color_temp_id': null,
            'product_color_name': 'Red',
            'size_id': 21,
            'size_name': 'Small',
            'unit_id': null,
            'unit_name': null,
            'is_active': true,
            'is_default': false,
          },
          {
            'key': 'temp:variant-new-1',
            'id': null,
            'temp_id': 'variant-new-1',
            'sku': 'MODEL-BLUE',
            'variant_name': null,
            'product_color_id': null,
            'product_color_temp_id': 'color-blue',
            'product_color_name': 'Blue',
            'size_id': null,
            'size_name': null,
            'unit_id': null,
            'unit_name': null,
            'is_active': true,
            'is_default': false,
          },
        ]),
      );
      await pumpEventQueue();

      final draftVariant = section.variants.singleWhere(
        (variant) => variant.tempId != null,
      );
      expect(draftVariant.variantRef, 'temp:variant-new-1');
      expect(
        section.addFactoryBarcode(
          variantId: draftVariant.id,
          barcode: 'DRAFT-NEW-128',
          barcodeType: 'CODE128',
        ),
        isTrue,
      );
      final rows = section.buildPayload()['barcodes'] as List;
      final row = rows.single as Map<String, Object?>;
      expect(row['variant_temp_id'], 'variant-new-1');
      expect(row.containsKey('variant_id'), isFalse);
      expect(row['source'], 'factory');

      final barcodeTempId = section.entries.last.tempId!;
      section.onSaved(
        _saveResult(
          barcodeIds: {barcodeTempId: 701},
          generatedBarcodes: const {},
          variantIds: const {'variant-new-1': 501},
        ),
        submittedPayload: section.buildPayload(),
      );
      await pumpEventQueue();
      expect(section.entries.last.variantId, 501);
      expect(section.entries.last.variantTempId, isNull);
      expect(section.entries.last.variantRef, 'id:501');
      final preview = seen.whereType<BarcodesPreviewSlice>().last;
      expect(preview.values.last.keys.toSet(), {
        'key',
        'id',
        'temp_id',
        'variant_ref',
        'barcode',
        'barcode_type',
        'source',
        'is_primary',
        'is_active',
        'pending_generation',
      });
      expect(preview.values.last['variant_ref'], 'id:501');
      expect(
        seen
            .whereType<StepStatusSlice>()
            .lastWhere((slice) => slice.source == 'p8')
            .isComplete,
        isTrue,
      );

      await subscription.cancel();
      section.dispose();
      await hub.close();
    },
  );

  test('empty state returns when the product has no variants', () async {
    final api = _BarcodeApi()..variantRows.clear();
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(api),
      ),
    );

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
    expect(
      section.validate().map((issue) => issue.messageKey),
      contains(ProductBarcodesKeys.primaryRequired),
    );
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
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(api),
      ),
    );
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
    expect(section.setPrimary(id: second.id, tempId: second.tempId), isTrue);
    expect(
      section.entries
          .where((entry) => entry.isPrimary)
          .map((entry) => entry.barcode),
      ['factory-second'],
    );
  });

  test(
    'internal barcode generation is unique and uses the B-57 contract',
    () async {
      final api = _BarcodeApi()
        ..barcodeRows.removeWhere((row) => row['source'] == 'internal');
      final section = ProductBarcodesSection(
        productId: 91,
        repository: ProductBarcodesRepositoryImpl(
          ProductBarcodesRemoteDataSourceImpl(api),
        ),
      );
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
      final section = ProductBarcodesSection(
        productId: 91,
        repository: ProductBarcodesRepositoryImpl(
          ProductBarcodesRemoteDataSourceImpl(api),
        ),
      );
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
      section.addFactoryBarcode(variantId: 5, barcode: '4006381333932'),
      isFalse,
    );
    expect(section.hasInvalidFactoryDraft, isTrue);
    expect(section.isDirty, isTrue);
    expect(section.validate(), isNotEmpty);

    expect(
      section.addFactoryBarcode(variantId: 5, barcode: '4006381333931'),
      isTrue,
    );
    expect(section.hasInvalidFactoryDraft, isFalse);
    expect(section.validate(), isEmpty);
  });

  test(
    'product-wide internal generation targets only variants without a primary',
    () async {
      final api = _BarcodeApi()..barcodeRows.clear();
      final section = ProductBarcodesSection(
        productId: 91,
        repository: ProductBarcodesRepositoryImpl(
          ProductBarcodesRemoteDataSourceImpl(api),
        ),
      );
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
    },
  );

  test('an unsaved primary is dropped when it is replaced', () async {
    final api = _BarcodeApi()..barcodeRows.clear();
    final section = ProductBarcodesSection(
      productId: 91,
      repository: ProductBarcodesRepositoryImpl(
        ProductBarcodesRemoteDataSourceImpl(api),
      ),
    );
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
  test(
    'global barcode owner lookup blocks duplicates and shows the owning SKU',
    () async {
      final repository = _OwnerRepository(
        const Right(
          BarcodeOwner(
            barcodeId: 99,
            variantId: 12,
            productId: 44,
            sku: 'OTHER-SKU',
            isActive: true,
          ),
        ),
      );
      final section = ProductBarcodesSection(
        productId: 91,
        repository: repository,
      )..variants = const [ProductBarcodeVariant(id: 5, sku: 'MODEL-RED')];

      expect(
        await section.addFactoryBarcodeWithPreflight(
          variantId: 5,
          barcode: 'DUPLICATE-128',
          barcodeType: 'CODE128',
        ),
        isFalse,
      );
      expect(section.lastDuplicateOwner?.sku, 'OTHER-SKU');
      expect(section.entries, isEmpty);
      section.dispose();
    },
  );

  test(
    'barcode owner lookup failure fails closed without adding a barcode',
    () async {
      final repository = _OwnerRepository(Left(ServerFailure()));
      final section = ProductBarcodesSection(
        productId: 91,
        repository: repository,
      )..variants = const [ProductBarcodeVariant(id: 5, sku: 'MODEL-RED')];

      expect(
        await section.addFactoryBarcodeWithPreflight(
          variantId: 5,
          barcode: 'DUPLICATE-128',
          barcodeType: 'CODE128',
        ),
        isFalse,
      );
      expect(section.lastLookupFailed, isTrue);
      expect(section.entries, isEmpty);
      section.dispose();
    },
  );
}

class _OwnerRepository implements ProductBarcodesRepository {
  const _OwnerRepository(this.ownerResult);
  final Either<Failure, BarcodeOwner?> ownerResult;

  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) async =>
      const Right(ProductBarcodesData(variants: [], entries: []));

  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) async =>
      ownerResult;

  @override
  Future<Either<Failure, Map<String, BarcodeOwner>>> findOwners(
    List<String> barcodes,
  ) async => ownerResult.fold(
    (failure) => Left(failure),
    (owner) => Right({
      if (owner != null)
        for (final barcode in barcodes) barcode: owner,
    }),
  );
}
