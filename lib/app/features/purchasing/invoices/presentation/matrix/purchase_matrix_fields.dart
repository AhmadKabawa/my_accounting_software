import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import 'purchase_draft_quick_fill.dart';
import 'purchase_variant_matrix.dart';

/// The same fill controls and color-by-size editor for add and draft entry.
class PurchaseMatrixFields extends StatelessWidget {
  const PurchaseMatrixFields({
    super.key,
    required this.matrix,
    required this.quantity,
    required this.cost,
    required this.currencyCode,
    required this.enabled,
    required this.showDetails,
    required this.onValidation,
  });

  final PurchaseVariantMatrix matrix;
  final TextEditingController quantity;
  final TextEditingController cost;
  final String currencyCode;
  final bool enabled;
  final bool showDetails;
  final ValueChanged<AppKey?> onValidation;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      AppText.raw(currencyCode, type: AppTextType.bodySmall),
      PurchaseDraftQuickFill(
        matrix: matrix,
        quantity: quantity,
        cost: cost,
        enabled: enabled,
        showColorScope: showDetails,
        onValidation: onValidation,
      ),
      if (showDetails)
        AppMatrixEditor(
          controller: matrix.controller,
          allowEnableDisabledCells: false,
          readOnly: !enabled,
        ),
    ],
  );
}
