import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';

import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import '../../../support/fake_catalog_api_client.dart';

const _layer = BarcodeMatrixBinding.layerId;
const _validA = '4006381333931';
const _validB = '5901234123457';
const _validC = '5901234123464';
const _badCheck = '4006381333932';

/// Red S (5), Red M (6), Blue S (7); Blue M does not exist.
class _MatrixApi extends FakeCatalogApiClient {
  final variantRows = <Map<String, dynamic>>[
    _variant(5, 'RED-S', 11, 'Red', 21, 'S'),
    _variant(6, 'RED-M', 11, 'Red', 22, 'M'),
    _variant(7, 'BLUE-S', 12, 'Blue', 21, 'S'),
    {..._variant(8, 'OLD', 12, 'Blue', 22, 'M'), 'is_active': false},
  ];
  final barcodeRows = <Map<String, dynamic>>[
    {
      'id': 71,
      'variant_id': 5,
      'barcode': _validA,
      'barcode_type': 'EAN13',
      'source': 'factory',
      'is_primary': true,
      'is_active': true,
    },
  ];

  static Map<String, dynamic> _variant(
    int id,
    String sku,
    int colorId,
    String color,
    int sizeId,
    String size,
  ) => {
    'variant_id': id,
    'sku': sku,
    'is_active': true,
    'product_color_id': colorId,
    'color_name': color,
    'size_id': sizeId,
    'size_name': size,
  };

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
    final rows = path.toStringPath().endsWith('/v_variant_attributes')
        ? variantRows
        : barcodeRows;
    return ApiSuccess<T>(fromJsonList!(rows));
  }
}

Future<(ProductBarcodesSection, BarcodeMatrixBinding)> _load() async {
  final section = ProductBarcodesSection(
    productId: 91,
    repository: ProductBarcodesRepositoryImpl(
      ProductBarcodesRemoteDataSourceImpl(_MatrixApi()),
    ),
  );
  await section.load();
  final binding = BarcodeMatrixBinding(
    section: section,
    noColorLabel: 'No color',
    noSizeLabel: 'No size',
  );
  addTearDown(binding.dispose);
  return (section, binding);
}

MatrixCellKey _key(String color, String size) => MatrixCellKey(color, size);

void main() {
  test(
    'inactive variants remain visible but are excluded from matrix cells',
    () async {
      final (section, binding) = await _load();
      expect(section.variants.map((variant) => variant.id), [5, 6, 7, 8]);
      expect(section.activeVariants.map((variant) => variant.id), [5, 6, 7]);
      expect(
        binding.controller.stateOf(_key('12', '22')),
        MatrixCellState.disabled,
      );
    },
  );

  test('matrix is offered only when variants differ by color or size', () {
    expect(BarcodeMatrixBinding.supports(const []), isFalse);
    expect(
      BarcodeMatrixBinding.supports(const [
        ProductBarcodeVariant(id: 1, sku: 'A'),
      ]),
      isFalse,
    );
    expect(
      BarcodeMatrixBinding.supports(const [
        ProductBarcodeVariant(id: 1, sku: 'A'),
        ProductBarcodeVariant(id: 2, sku: 'B'),
      ]),
      isFalse,
    );
    expect(
      BarcodeMatrixBinding.supports(const [
        ProductBarcodeVariant(id: 1, sku: 'A', productColorId: 1),
        ProductBarcodeVariant(id: 2, sku: 'B', productColorId: 2),
      ]),
      isTrue,
    );
  });

  test(
    'cells without a variant are disabled, real variants are locked',
    () async {
      final (_, binding) = await _load();
      final controller = binding.controller;

      expect(controller.layers.single.readOnlyLocked, isFalse);
      expect(controller.layers.single.manualSourceLabelKey, isNotNull);
      expect(controller.layers.single.autoSourceLabelKey, isNotNull);
      expect(controller.stateOf(_key('11', '21')), MatrixCellState.locked);
      expect(controller.stateOf(_key('12', '22')), MatrixCellState.disabled);
      expect(controller.valueOf(_layer, _key('11', '21')).text, _validA);
      expect(controller.valueOf(_layer, _key('11', '22')).isFilled, isFalse);
    },
  );

  test(
    'a typed barcode becomes the variant primary with its detected type',
    () async {
      final (section, binding) = await _load();

      binding.controller.setCell(_layer, _key('11', '22'), _validB);

      final primary = section.primaryOf(6)!;
      expect(primary.barcode, _validB);
      expect(primary.barcodeType, 'EAN13');
      expect(primary.source, 'factory');
      expect(section.hasInvalidDraft, isFalse);
      expect(binding.sourceChanged, isFalse);
      final rows = section.buildPayload()['barcodes'] as List;
      expect(rows, hasLength(1));
      expect((rows.single as Map)['variant_id'], 6);
    },
  );

  test('a wrong check digit is not applied and blocks saving', () async {
    final (section, binding) = await _load();

    binding.controller.setCell(_layer, _key('11', '22'), _badCheck);

    expect(section.primaryOf(6), isNull);
    expect(section.hasInvalidDraft, isTrue);
    expect(section.isDirty, isTrue);
    expect(section.validate(), isNotEmpty);

    binding.controller.setCell(_layer, _key('11', '22'), _validB);
    expect(section.hasInvalidDraft, isFalse);
    expect(section.validate(), isEmpty);
  });

  test('a barcode used by another variant is refused', () async {
    final (section, binding) = await _load();

    binding.controller.setCell(_layer, _key('11', '22'), _validA);

    expect(section.primaryOf(6), isNull);
    expect(section.hasInvalidDraft, isTrue);
  });

  test('replacing a saved primary retires it and saves the new one', () async {
    final (section, binding) = await _load();

    binding.controller.setCell(_layer, _key('11', '21'), _validC);

    expect(section.primaryOf(5)!.barcode, _validC);
    final old = section.entries.firstWhere((entry) => entry.id == 71);
    expect(old.isActive, isFalse);
    expect(old.isPrimary, isFalse);
    final rows = section.buildPayload()['barcodes'] as List;
    expect(rows, hasLength(2));
    expect((rows.first as Map)['id'], 71);
    expect((rows.last as Map)['is_primary'], isTrue);
  });

  test('clearing a cell deactivates its primary', () async {
    final (section, binding) = await _load();

    binding.controller.setCell(_layer, _key('11', '21'), '');

    expect(section.primaryOf(5), isNull);
    expect(section.entries.single.isActive, isFalse);
  });

  test('generate marks empty cells for owner barcodes at save time', () async {
    final (section, binding) = await _load();

    final result = binding.controller.apply(
      _layer,
      const MatrixScope.all(),
      MatrixOperation.generate,
    );

    expect(result.status, MatrixApplyStatus.applied);
    expect(section.primaryOf(6)!.generateInternal, isTrue);
    expect(section.primaryOf(7)!.generateInternal, isTrue);
    expect(section.primaryOf(5)!.barcode, _validA);
    final rows = section.buildPayload()['barcodes'] as List;
    expect(
      rows.map((row) => (row as Map)['generate_internal']),
      everyElement(isTrue),
    );
  });

  test('enabling a combination without a variant is undone', () async {
    final (_, binding) = await _load();
    final controller = binding.controller;

    controller.setDisabled([_key('12', '22')], disabled: false);

    expect(controller.stateOf(_key('12', '22')), MatrixCellState.disabled);
  });

  test('changes made elsewhere rebuild the matrix from the section', () async {
    final (section, binding) = await _load();

    section.deactivate(71, null);
    expect(binding.sourceChanged, isTrue);

    binding.rebuild();
    expect(binding.sourceChanged, isFalse);
    expect(
      binding.controller.valueOf(_layer, _key('11', '21')).isFilled,
      isFalse,
    );
  });
}
