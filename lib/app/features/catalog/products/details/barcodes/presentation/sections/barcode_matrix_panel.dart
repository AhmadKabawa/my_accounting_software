import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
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

  Widget _legendItem(
    BuildContext context,
    AppIconData icon,
    ProductBarcodesKeys label,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon(icon),
      SizedBox(width: context.ui.spacing.xs),
      AppText(label, type: AppTextType.bodySmall),
    ],
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(ProductBarcodesKeys.matrixHelp, type: AppTextType.bodySmall),
      SizedBox(height: context.ui.spacing.xs),
      AppText(ProductBarcodesKeys.sourceLegendTitle, type: AppTextType.labelSmall),
      SizedBox(height: context.ui.spacing.xs),
      Wrap(
        spacing: context.ui.spacing.md,
        runSpacing: context.ui.spacing.xs,
        children: [
          _legendItem(
            context,
            AppIcons.tags,
            ProductBarcodesKeys.factorySource,
          ),
          _legendItem(
            context,
            AppIcons.scan,
            ProductBarcodesKeys.internalSource,
          ),
        ],
      ),
      SizedBox(height: context.ui.spacing.sm),
      IgnorePointer(
        ignoring: widget.readOnly,
        child: AppMatrixEditor(
          controller: _binding.controller,
          rowHeaderBuilder: (context, item) => AppText.raw(item.label),
          columnHeaderBuilder: (context, item) => AppText.raw(item.label),
        ),
      ),
    ],
  );
}
