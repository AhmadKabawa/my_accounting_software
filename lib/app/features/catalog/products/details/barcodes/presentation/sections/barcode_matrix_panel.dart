import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

/// Color x size editor of each variant's primary barcode. Edits are written
/// to [section] as they are made (see [BarcodeMatrixBinding]); changes made
/// elsewhere on the section rebuild the matrix from it.
class BarcodeMatrixPanel extends StatefulWidget {
  const BarcodeMatrixPanel({
    super.key,
    required this.section,
    required this.readOnly,
    required this.noColorLabel,
    required this.noSizeLabel,
  });

  final ProductBarcodesSection section;
  final bool readOnly;
  final String noColorLabel;
  final String noSizeLabel;

  @override
  State<BarcodeMatrixPanel> createState() => _BarcodeMatrixPanelState();
}

class _BarcodeMatrixPanelState extends State<BarcodeMatrixPanel> {
  late BarcodeMatrixBinding _binding;

  @override
  void initState() {
    super.initState();
    _binding = BarcodeMatrixBinding(
      section: widget.section,
      noColorLabel: widget.noColorLabel,
      noSizeLabel: widget.noSizeLabel,
    );
  }

  @override
  void didUpdateWidget(covariant BarcodeMatrixPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) {
      _binding.dispose();
      _binding = BarcodeMatrixBinding(
        section: widget.section,
        noColorLabel: widget.noColorLabel,
        noSizeLabel: widget.noSizeLabel,
      );
    } else if (_binding.sourceChanged) {
      _binding.rebuild();
    }
  }

  @override
  void dispose() {
    _binding.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final longPrimaryValues = widget.section.activeVariants
        .map((variant) => (
              variant: variant,
              entry: widget.section.primaryOf(variant.id),
            ))
        .where(
          (item) =>
              item.entry != null &&
              !item.entry!.generateInternal &&
              item.entry!.barcode.length > 12,
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ProductBarcodesKeys.matrixHelp, type: AppTextType.bodySmall),
        SizedBox(height: context.ui.spacing.sm),
        IgnorePointer(
          ignoring: widget.readOnly,
          child: AppMatrixEditor(
            controller: _binding.controller,
            rowHeaderBuilder: (context, item) => AppText.raw(item.label),
            columnHeaderBuilder: (context, item) => AppText.raw(item.label),
          ),
        ),
        if (longPrimaryValues.isNotEmpty) ...[
          SizedBox(height: context.ui.spacing.md),
          AppText(
            ProductBarcodesKeys.matrixFullValues,
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.xs),
          for (final item in longPrimaryValues)
            Padding(
              padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
              child: Wrap(
                spacing: context.ui.spacing.sm,
                runSpacing: context.ui.spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppText.raw(item.variant.sku, type: AppTextType.labelSmall),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(
                      item.entry!.barcode,
                      type: AppTextType.codeMono,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
