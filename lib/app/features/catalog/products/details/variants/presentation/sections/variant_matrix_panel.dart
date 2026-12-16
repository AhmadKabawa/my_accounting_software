import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../cubit/variant_draft.dart';
import '../../domain/variant_unit_record.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_unit_picker.dart';
import '../logic/variant_matrix_suggestions.dart';
import '../logic/variant_combination_calculator.dart';

class VariantMatrixPanel extends StatefulWidget {
  const VariantMatrixPanel({
    super.key,
    required this.productId,
    required this.colors,
    required this.sizes,
    required this.rows,
    required this.modelCode,
    required this.units,
    required this.selectedUnitId,
    required this.enabled,
    this.requiresVariantOptionValues = false,
    this.actionLabelKey = ProductVariantsKeys.generateVariants,
    required this.onUnitChanged,
    required this.onSelectionChanged,
    this.onPreflightSelection,
  });

  final int productId;
  final List<VariantColorOption> colors;
  final List<VariantSizeOption> sizes;
  final List<VariantDraft> rows;
  final String modelCode;
  final List<VariantUnitRecord> units;
  final int? selectedUnitId;
  final bool enabled;
  final bool requiresVariantOptionValues;
  final AppKey actionLabelKey;
  final ValueChanged<int?> onUnitChanged;
  final ValueChanged<List<({String? colorKey, int? sizeId, String sku})>>
      onSelectionChanged;
  final Future<bool> Function(List<({String? colorKey, int? sizeId, String sku})>)?
      onPreflightSelection;

  @override
  State<VariantMatrixPanel> createState() => _VariantMatrixPanelState();
}

class _VariantMatrixPanelState extends State<VariantMatrixPanel> {
  static const _maxCombinations = 200;

  Future<void> _openGenerator() async {
    final selectedColorKeys = widget.colors.map((color) => color.key).toSet();
    final selectedSizes = widget.sizes.map((size) => size.id).toSet();
    var selectedUnitId = widget.selectedUnitId;
    ProductVariantsKeys? localError;

    await showAppFormDialog<bool>(
      context,
      (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final combinationSummary = VariantCombinationCalculator.calculate(
            colors: widget.colors
                .where((color) => selectedColorKeys.contains(color.key))
                .toList(growable: false),
            sizes: widget.sizes
                .where((size) => selectedSizes.contains(size.id))
                .toList(growable: false),
            rows: widget.rows,
            limit: _maxCombinations,
          );
          final eligiblePairs = {
            for (final candidate in combinationSummary.candidates)
              '${candidate.color?.key ?? 'null'}:${candidate.size?.id ?? 'null'}',
          };
          final suggestions = VariantMatrixSuggestions.build(
            productId: widget.productId,
            modelCode: widget.modelCode,
            colorOptions: widget.colors,
            sizes: widget.sizes,
            rows: widget.rows,
            selectedColorKeys: selectedColorKeys,
            selectedSizes: selectedSizes,
          ).where((suggestion) =>
              eligiblePairs.contains(
                '${suggestion.color?.key ?? 'null'}:${suggestion.size?.id ?? 'null'}',
              )).toList(growable: false);
          final overLimit = combinationSummary.exceedsLimit;
          final canGenerate = suggestions.isNotEmpty && !overLimit;
          return AppFormDialog(
            titleKey: ProductVariantsKeys.generateVariantsTitle,
            subtitleKey: ProductVariantsKeys.generateVariantsDescription,
            saveLabelKey: ProductVariantsKeys.generateVariants,
            cancelLabelKey: ProductVariantsKeys.cancelGeneration,
            isEditing: false,
            dirty: false,
            requireDirtyToSave: false,
            saveEnabled: canGenerate,
            onSave: () async {
              final selection = [
                for (final suggestion in suggestions)
                  (
                    colorKey: suggestion.color?.key,
                    sizeId: suggestion.size?.id,
                    sku: suggestion.existing?.isSkuManual == true
                        ? suggestion.existing!.sku
                        : '',
                  ),
              ];
              final preflight = widget.onPreflightSelection;
              if (preflight != null) {
                final accepted = await preflight(selection);
                if (!accepted) {
                  setDialogState(() {
                    localError = ProductVariantsKeys.skuPreflightFailed;
                  });
                  return;
                }
              } else {
                widget.onSelectionChanged(selection);
              }
              widget.onUnitChanged(selectedUnitId);
              Navigator.of(dialogContext).pop(true);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (localError != null) ...[
                  InlineBanner(
                    messageKey: localError!,
                    variant: InlineBannerVariant.error,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                ],
                AppText(
                  ProductVariantsKeys.selectedColorKeys,
                  type: AppTextType.labelMedium,
                ),
                SizedBox(height: context.ui.spacing.xs),
                if (widget.colors.isEmpty)
                  const AppText(ProductVariantsKeys.noColors)
                else
                  AppChipSelect<String>(
                    options: [
                      for (final color in widget.colors)
                        AppChipOption(value: color.key, label: color.name),
                    ],
                    selected: selectedColorKeys,
                    onChanged: (value) => setDialogState(() {
                      selectedColorKeys
                        ..clear()
                        ..addAll(value);
                    }),
                  ),
                SizedBox(height: context.ui.spacing.md),
                AppText(
                  ProductVariantsKeys.selectedSizes,
                  type: AppTextType.labelMedium,
                ),
                SizedBox(height: context.ui.spacing.xs),
                if (widget.sizes.isEmpty)
                  const AppText(ProductVariantsKeys.noSizes)
                else
                  AppChipSelect<int>(
                    options: [
                      for (final size in widget.sizes)
                        AppChipOption(value: size.id, label: size.name),
                    ],
                    selected: selectedSizes,
                    onChanged: (value) => setDialogState(() {
                      selectedSizes
                        ..clear()
                        ..addAll(value);
                    }),
                  ),
                SizedBox(height: context.ui.spacing.md),
                VariantMatrixUnitPicker(
                  units: widget.units,
                  selectedUnitId: selectedUnitId,
                  enabled: widget.enabled,
                  onChanged: (value) =>
                      setDialogState(() => selectedUnitId = value),
                ),
                SizedBox(height: context.ui.spacing.md),
                AppText.raw(
                  '${ProductVariantsKeys.generationCount.tr(context: context)}: ${combinationSummary.totalToGenerate} / $_maxCombinations',
                  type: AppTextType.labelMedium,
                ),
                if (overLimit) ...[
                  SizedBox(height: context.ui.spacing.xs),
                  const InlineBanner(
                    messageKey: ProductVariantsKeys.generationLimitReached,
                    variant: InlineBannerVariant.error,
                  ),
                ],
                if (suggestions.isEmpty) ...[
                  SizedBox(height: context.ui.spacing.xs),
                  const AppText(ProductVariantsKeys.noSelectedCombinations),
                ],
                if (suggestions.isNotEmpty) ...[
                  SizedBox(height: context.ui.spacing.sm),
                  AppText(
                    ProductVariantsKeys.skuPreview,
                    type: AppTextType.labelMedium,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  for (final suggestion in suggestions.take(12))
                    Padding(
                      padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText.raw(
                            '${suggestion.color?.name ?? ProductVariantsKeys.noColor.tr(context: context)} / ${suggestion.size?.name ?? ProductVariantsKeys.noSize.tr(context: context)} — ${suggestion.sku}',
                            type: AppTextType.bodySmall,
                          ),
                          AppText.raw(
                            suggestion.status.tr(context: context),
                            type: AppTextType.bodySmall,
                            color: context.ui.theme.colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  if (suggestions.length > 12)
                    AppText.raw(
                      '+${suggestions.length - 12}',
                      type: AppTextType.bodySmall,
                      color: context.ui.theme.colors.onSurfaceVariant,
                    ),
                ],
              ],
            ),
          );
        },
      ),
      sheetOnTablet: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.requiresVariantOptionValues) {
      return const InlineBanner(
        messageKey: ProductVariantsKeys.requiredOptionValuesUnsupported,
        variant: InlineBannerVariant.error,
      );
    }
    if (!widget.enabled) {
      return const AppText(ProductVariantsKeys.matrixReadOnly);
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppButton(
        widget.actionLabelKey,
        onPressed: _openGenerator,
        variant: AppButtonVariant.primary,
      ),
    );
  }
}

