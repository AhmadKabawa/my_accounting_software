import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

/// Experimental color x size matrix. Each cell represents one variant and
/// displays its active primary barcode. Additional factory barcodes remain
/// available in the full list view.
class BarcodeMatrixPreview extends StatefulWidget {
  const BarcodeMatrixPreview({
    super.key,
    required this.section,
    required this.readOnly,
  });

  final ProductBarcodesSection section;
  final bool readOnly;

  @override
  State<BarcodeMatrixPreview> createState() => _BarcodeMatrixPreviewState();
}

class _BarcodeMatrixPreviewState extends State<BarcodeMatrixPreview> {
  late MatrixController _controller;
  late String _sourceSnapshot;

  @override
  void initState() {
    super.initState();
    _sourceSnapshot = _snapshot(widget.section);
    _controller = _createController(context, widget.section);
  }

  @override
  void didUpdateWidget(covariant BarcodeMatrixPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextSnapshot = _snapshot(widget.section);
    if (nextSnapshot == _sourceSnapshot) return;
    _sourceSnapshot = nextSnapshot;
    _controller.dispose();
    _controller = _createController(context, widget.section);
  }

  String _snapshot(ProductBarcodesSection section) => [
    for (final variant in section.variants)
      '${variant.id}:${variant.sku}:${variant.productColorId}:'
          '${variant.colorName}:${variant.sizeId}:${variant.sizeName}',
    for (final entry in section.entries)
      '${entry.id}:${entry.tempId}:${entry.variantId}:${entry.barcode}:'
          '${entry.source}:${entry.isPrimary}:${entry.isActive}:'
          '${entry.generateInternal}',
  ].join('|');

  MatrixController _createController(
    BuildContext context,
    ProductBarcodesSection section,
  ) {
    const layerId = 'barcode';
    final colorsById = <String, MatrixAxisItem>{};
    final sizesById = <String, MatrixAxisItem>{};

    for (final variant in section.variants) {
      final colorId = variant.productColorId?.toString() ?? 'none';
      final sizeId = variant.sizeId?.toString() ?? 'none';
      colorsById.putIfAbsent(
        colorId,
        () => MatrixAxisItem(
          id: colorId,
          label: variant.colorName ??
              ProductBarcodesKeys.noColorAxis.tr(context: context),
        ),
      );
      sizesById.putIfAbsent(
        sizeId,
        () => MatrixAxisItem(
          id: sizeId,
          label: variant.sizeName ??
              ProductBarcodesKeys.noSizeAxis.tr(context: context),
        ),
      );
    }

    final rows = colorsById.values.toList(growable: false);
    final columns = sizesById.values.toList(growable: false);
    final variantByCell = <MatrixCellKey, ProductBarcodeVariant>{};
    for (final variant in section.variants) {
      final key = MatrixCellKey(
        variant.productColorId?.toString() ?? 'none',
        variant.sizeId?.toString() ?? 'none',
      );
      variantByCell.putIfAbsent(key, () => variant);
    }

    final values = <MatrixCellKey, MatrixCellValue>{};
    final external = <String>{};
    for (final entry in section.entries) {
      if (!entry.isActive || entry.generateInternal) continue;
      if (!entry.isPrimary) {
        external.add(entry.barcode);
      }
    }

    for (final item in variantByCell.entries) {
      final primary = section.entries.where(
        (entry) =>
            entry.variantId == item.value.id &&
            entry.isActive &&
            entry.isPrimary,
      );
      if (primary.isEmpty) continue;
      final entry = primary.first;
      values[item.key] = entry.generateInternal
          ? const MatrixCellValue('', MatrixSource.auto)
          : MatrixCellValue(entry.barcode, MatrixSource.manual);
    }

    final controller = MatrixController(
      rows: rows,
      columns: columns,
      layers: const [
        MatrixLayer(
          id: layerId,
          labelKey: ProductBarcodesKeys.matrixCellLabel,
          kind: MatrixValueKind.text,
          unique: true,
          scannable: true,
        ),
      ],
      initialValues: {layerId: values},
    );
    controller.setExternalConflicts(layerId, external);
    return controller;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const InlineBanner(
        messageKey: ProductBarcodesKeys.matrixPreviewNotice,
        variant: InlineBannerVariant.info,
      ),
      SizedBox(height: context.ui.spacing.sm),
      IgnorePointer(
        ignoring: widget.readOnly,
        child: AppMatrixEditor(
          controller: _controller,
          rowHeaderBuilder: (context, item) => AppText.raw(item.label),
          columnHeaderBuilder: (context, item) =>
              const AppText(ProductBarcodesKeys.matrixCellLabel),
        ),
      ),
    ],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
