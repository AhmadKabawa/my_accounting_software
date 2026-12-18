import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

const _noAxis = 'none';

class _BuiltMatrix {
  const _BuiltMatrix(this.controller, this.variantByCell);

  final MatrixController controller;
  final Map<MatrixCellKey, int> variantByCell;
}

/// Two-way link between the color x size barcode matrix and
/// [ProductBarcodesSection]: the section stays the single source of truth,
/// the matrix is an editor over each variant's primary barcode.
///
/// Cells with a variant are `locked` (they can never be disabled here: variants
/// are managed in the variants tab); combinations without a variant are
/// `disabled`. Every edit is pushed to the section when it is valid.
class BarcodeMatrixBinding {
  BarcodeMatrixBinding({
    required this.section,
    required String noColorLabel,
    required String noSizeLabel,
  }) : _noColorLabel = noColorLabel,
       _noSizeLabel = noSizeLabel,
       _built = _build(section, noColorLabel, noSizeLabel),
       _snapshot = snapshotOf(section) {
    _built.controller.addListener(_pushToSection);
  }

  static const layerId = 'barcode';

  final ProductBarcodesSection section;
  final String _noColorLabel;
  final String _noSizeLabel;
  _BuiltMatrix _built;
  String _snapshot;
  bool _syncing = false;

  MatrixController get controller => _built.controller;

  /// The matrix helps only when variants really differ by color or size.
  static bool supports(List<ProductBarcodeVariant> variants) =>
      variants.where((variant) => variant.isActive).length > 1 &&
      variants
          .where((variant) => variant.isActive)
          .any(
            (variant) =>
                variant.productColorId != null || variant.sizeId != null,
          );

  /// What the section looks like to the matrix; used to detect changes made
  /// elsewhere (advanced panel, reload, discard).
  static String snapshotOf(ProductBarcodesSection section) => [
    for (final variant in section.variants)
      '${variant.id}:${variant.sku}:${variant.productColorId}:'
          '${variant.colorName}:${variant.sizeId}:${variant.sizeName}',
    for (final entry in section.entries)
      '${entry.id}:${entry.tempId}:${entry.variantId}:${entry.barcode}:'
          '${entry.source}:${entry.isPrimary}:${entry.isActive}:'
          '${entry.generateInternal}',
  ].join('|');

  bool get sourceChanged => snapshotOf(section) != _snapshot;

  /// Rebuilds the matrix from the section (drops undo history and any typed
  /// value that was not applied).
  void rebuild() {
    _built.controller
      ..removeListener(_pushToSection)
      ..dispose();
    _built = _build(section, _noColorLabel, _noSizeLabel);
    _snapshot = snapshotOf(section);
    section.markInvalidMatrixDraft(false);
    _built.controller.addListener(_pushToSection);
  }

  void dispose() {
    _built.controller
      ..removeListener(_pushToSection)
      ..dispose();
    section.markInvalidMatrixDraft(false);
  }

  static AppKey? _validate(String value) =>
      BarcodeFormat.hasValidCheckDigit(
        value,
        barcodeType: BarcodeFormat.detectType(value),
      )
      ? null
      : ProductBarcodesKeys.invalidCheckDigit;

  static String _colorId(ProductBarcodeVariant variant) =>
      variant.productColorId?.toString() ?? _noAxis;

  static String _sizeId(ProductBarcodeVariant variant) =>
      variant.sizeId?.toString() ?? _noAxis;

  static _BuiltMatrix _build(
    ProductBarcodesSection section,
    String noColorLabel,
    String noSizeLabel,
  ) {
    final colors = <String, MatrixAxisItem>{};
    final sizes = <String, MatrixAxisItem>{};
    final variantByCell = <MatrixCellKey, int>{};
    for (final variant in section.activeVariants) {
      final colorId = _colorId(variant);
      final sizeId = _sizeId(variant);
      colors.putIfAbsent(
        colorId,
        () => MatrixAxisItem(
          id: colorId,
          label: variant.colorName ?? noColorLabel,
        ),
      );
      sizes.putIfAbsent(
        sizeId,
        () =>
            MatrixAxisItem(id: sizeId, label: variant.sizeName ?? noSizeLabel),
      );
      variantByCell.putIfAbsent(
        MatrixCellKey(colorId, sizeId),
        () => variant.id,
      );
    }
    final rows = colors.values.toList(growable: false);
    final columns = sizes.values.toList(growable: false);

    final states = <MatrixCellKey, MatrixCellState>{};
    for (final row in rows) {
      for (final column in columns) {
        final key = MatrixCellKey(row.id, column.id);
        states[key] = variantByCell.containsKey(key)
            ? MatrixCellState.locked
            : MatrixCellState.disabled;
      }
    }

    final values = <MatrixCellKey, MatrixCellValue>{};
    final shown = <String>{};
    for (final item in variantByCell.entries) {
      final primary = section.primaryOf(item.value);
      if (primary == null) continue;
      if (primary.generateInternal) {
        values[item.key] = const MatrixCellValue('', MatrixSource.auto);
      } else if (primary.source == 'internal') {
        values[item.key] = MatrixCellValue(primary.barcode, MatrixSource.auto);
        shown.add(primary.barcode);
      } else {
        values[item.key] = MatrixCellValue(
          primary.barcode,
          MatrixSource.manual,
        );
        shown.add(primary.barcode);
      }
    }
    final external = <String>{
      for (final entry in section.entries)
        if (entry.barcode.isNotEmpty && !shown.contains(entry.barcode))
          entry.barcode,
    };

    final controller = MatrixController(
      rows: rows,
      columns: columns,
      layers: [
        MatrixLayer(
          id: layerId,
          labelKey: ProductBarcodesKeys.matrixCellLabel,
          kind: MatrixValueKind.text,
          unique: true,
          autoOnSave: true,
          scannable: true,
          validator: _validate,
          manualSourceLabelKey: ProductBarcodesKeys.factorySource,
          autoSourceLabelKey: ProductBarcodesKeys.internalSource,
        ),
      ],
      initialValues: {layerId: values},
      initialStates: states,
    )..setExternalConflicts(layerId, external);
    return _BuiltMatrix(controller, variantByCell);
  }

  void _pushToSection() {
    if (_syncing) return;
    _syncing = true;
    try {
      final controller = _built.controller;
      final orphans = [
        for (final row in controller.rows)
          for (final column in controller.columns)
            if (!_built.variantByCell.containsKey(
                  MatrixCellKey(row.id, column.id),
                ) &&
                controller.isActive(MatrixCellKey(row.id, column.id)))
              MatrixCellKey(row.id, column.id),
      ];
      if (orphans.isNotEmpty) controller.setDisabled(orphans, disabled: true);

      for (final item in _built.variantByCell.entries) {
        final value = controller.valueOf(layerId, item.key);
        if (value.isPendingAuto) {
          section.useInternalAsPrimary(item.value);
        } else if (value.source == MatrixSource.auto) {
          continue;
        } else if (value.text.isEmpty) {
          section.clearPrimaryBarcode(item.value);
        } else if (controller.errorFor(layerId, item.key) == null) {
          section.setPrimaryFactoryBarcode(
            variantId: item.value,
            barcode: value.text,
          );
        }
      }
      section.markInvalidMatrixDraft(controller.invalidCount(layerId) > 0);
      _snapshot = snapshotOf(section);
    } finally {
      _syncing = false;
    }
  }
}
