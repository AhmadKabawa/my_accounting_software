import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_cell.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../localization/purchase_entry_keys.dart';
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
    this.entryContext,
    this.validation,
    this.detailsAction,
    this.showFilledSummary = true,
  });

  final PurchaseVariantMatrix matrix;
  final TextEditingController quantity;
  final TextEditingController cost;
  final String currencyCode;
  final bool enabled;
  final bool showDetails;
  final ValueChanged<AppKey?> onValidation;
  final Widget? entryContext;
  final AppKey? validation;
  final Widget? detailsAction;
  final bool showFilledSummary;

  Widget _cell(
    BuildContext context,
    MatrixController controller,
    MatrixLayer layer,
    MatrixCellKey key,
  ) {
    final cell = MatrixCell(
      key: ValueKey((layer.id, key)),
      controller: controller,
      layer: layer,
      cellKey: key,
      allowEnableDisabled: false,
      readOnly: !enabled || layer.readOnly,
    );
    if (controller.isActive(key)) return cell;
    return Tooltip(
      message: CommonKeys.unavailable.tr(context: context),
      child: Stack(
        alignment: Alignment.center,
        children: [cell, const AppText(CommonKeys.noValue)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.ui.spacing;
    final fill = AppCard(
      child: FormSection(
        title: PurchaseEntryKeys.fillValues,
        children: [
          AppText.raw(
            PurchaseEntryKeys.costCurrency.tr(
              context: context,
              namedArgs: {'currency': currencyCode},
            ),
            type: AppTextType.bodyMedium,
          ),
          if (validation case final error?)
            InlineBanner(messageKey: error, variant: InlineBannerVariant.error),
          PurchaseDraftQuickFill(
            matrix: matrix,
            quantity: quantity,
            cost: cost,
            enabled: enabled,
            showDetails: showDetails,
            showFilledSummary: showFilledSummary,
            onValidation: onValidation,
          ),
        ],
      ),
    );
    final receiving = entryContext;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing.md,
      children: [
        if (receiving == null)
          fill
        else
          LayoutBuilder(
            builder: (context, constraints) {
              // Keep focus, scan state and the fill scope when resizing.
              final width = constraints.maxWidth;
              final paneWidth = width >= ScreenEngine.documentSplitBreakpoint
                  ? (width - spacing.md) / 2
                  : width;
              return Wrap(
                spacing: spacing.md,
                runSpacing: spacing.md,
                children: [
                  SizedBox(width: paneWidth, child: receiving),
                  SizedBox(width: paneWidth, child: fill),
                ],
              );
            },
          ),
        ?detailsAction,
        if (showDetails)
          FormSection(
            title: PurchaseEntryKeys.variantMatrix,
            description: PurchaseEntryKeys.variantMatrixHint,
            children: [
              AppMatrixEditor(
                controller: matrix.controller,
                allowEnableDisabledCells: false,
                readOnly: !enabled,
                cellBuilder: _cell,
              ),
            ],
          ),
      ],
    );
  }
}
