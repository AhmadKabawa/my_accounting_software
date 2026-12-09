import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

/// Experimental, local-only view of each variant's active primary barcode.
///
/// The full barcode list remains authoritative: additional factory barcodes
/// cannot be represented by one matrix cell per variant.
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
    _controller = _createController(widget.section);
  }

  @override
  void didUpdateWidget(covariant BarcodeMatrixPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextSnapshot = _snapshot(widget.section);
    if (nextSnapshot == _sourceSnapshot) return;
    _sourceSnapshot = nextSnapshot;
    _controller.dispose();
    _controller = _createController(widget.section);
  }

  String _snapshot(ProductBarcodesSection section) => [
    for (final variant in section.variants) '${variant.id}:${variant.sku}',
    for (final entry in section.entries)
      '${entry.id}:${entry.tempId}:${entry.variantId}:${entry.barcode}:'
          '${entry.source}:${entry.isPrimary}:${entry.isActive}:'
          '${entry.generateInternal}',
  ].join('|');

  MatrixController _createController(ProductBarcodesSection section) {
    const layerId = 'barcode';
    const columnId = 'primary';
    final rows = [
      for (final variant in section.variants)
        MatrixAxisItem(id: variant.id.toString(), label: variant.sku),
    ];
    const columns = [
      MatrixAxisItem(id: columnId, label: 'Primary barcode'),
    ];
    final values = <MatrixCellKey, MatrixCellValue>{};
    final external = <String>{};

    for (final variant in section.variants) {
      final key = MatrixCellKey(variant.id.toString(), columnId);
      final primary = section.entries.where(
        (entry) =>
            entry.variantId == variant.id && entry.isActive && entry.isPrimary,
      );
      if (primary.isNotEmpty) {
        final entry = primary.first;
        values[key] = entry.generateInternal
            ? const MatrixCellValue('', MatrixSource.auto)
            : MatrixCellValue(entry.barcode, MatrixSource.manual);
      }
    }

    for (final entry in section.entries) {
      if (!entry.isActive || entry.generateInternal) continue;
      final isDisplayedPrimary = section.entries.any(
        (candidate) =>
            candidate.variantId == entry.variantId &&
            candidate.isActive &&
            candidate.isPrimary &&
            (candidate.id != null
                ? candidate.id == entry.id
                : candidate.tempId == entry.tempId),
      );
      if (!isDisplayedPrimary) external.add(entry.barcode);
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
          columnHeaderBuilder: (context, item) => AppText.raw(item.label),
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
