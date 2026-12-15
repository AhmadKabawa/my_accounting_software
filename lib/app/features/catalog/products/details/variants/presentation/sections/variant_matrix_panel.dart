import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/domain/product_sku_generator.dart';
import '../cubit/variant_draft.dart';
import '../../domain/variant_unit_record.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_unit_picker.dart';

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
    required this.onUnitChanged,
    required this.onSelectionChanged,
  });

  final int productId;
  final List<VariantColorOption> colors;
  final List<VariantSizeOption> sizes;
  final List<VariantDraft> rows;
  final String modelCode;
  final List<VariantUnitRecord> units;
  final int? selectedUnitId;
  final bool enabled;
  final ValueChanged<int?> onUnitChanged;
  final ValueChanged<List<({String? colorKey, int? sizeId, String sku})>>
      onSelectionChanged;

  @override
  State<VariantMatrixPanel> createState() => _VariantMatrixPanelState();
}

class _VariantMatrixPanelState extends State<VariantMatrixPanel> {
  static const _maxCombinations = 200;

  Future<void> _openGenerator() async {
    final selectedColors = widget.colors.map((color) => color.key).toSet();
    final selectedSizes = widget.sizes.map((size) => size.id).toSet();
    var selectedUnitId = widget.selectedUnitId;

    await showAppFormDialog<bool>(
      context,
      (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final suggestions = _buildSuggestions(selectedColors, selectedSizes);
          final overLimit = suggestions.length > _maxCombinations;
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
              widget.onUnitChanged(selectedUnitId);
              widget.onSelectionChanged([
                for (final suggestion in suggestions)
                  (
                    colorKey: suggestion.color?.key,
                    sizeId: suggestion.size?.id,
                    sku: suggestion.existing?.isSkuManual == true
                        ? suggestion.existing!.sku
                        : '',
                  ),
              ]);
              Navigator.of(dialogContext).pop(true);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(
                  ProductVariantsKeys.selectedColors,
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
                    selected: selectedColors,
                    onChanged: (value) => setDialogState(() {
                      selectedColors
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
                  '${ProductVariantsKeys.generationCount.tr(context: context)}: ${suggestions.length} / $_maxCombinations',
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

  List<_VariantSuggestion> _buildSuggestions(
    Set<String> selectedColors,
    Set<int> selectedSizes,
  ) {
    if (widget.colors.isNotEmpty && selectedColors.isEmpty) return const [];
    if (widget.sizes.isNotEmpty && selectedSizes.isEmpty) return const [];

    final colors = widget.colors.isEmpty
        ? <VariantColorOption?>[null]
        : widget.colors
            .where((color) => selectedColors.contains(color.key))
            .map<VariantColorOption?>((color) => color)
            .toList();
    final sizes = widget.sizes.isEmpty
        ? <VariantSizeOption?>[null]
        : widget.sizes
            .where((size) => selectedSizes.contains(size.id))
            .map<VariantSizeOption?>((size) => size)
            .toList();

    final usedSkus = widget.rows.map((row) => row.sku).toList();
    final suggestions = <_VariantSuggestion>[];
    for (final color in colors) {
      for (final size in sizes) {
        VariantDraft? existing;
        for (final row in widget.rows) {
          final sameColor = color == null
              ? row.productColorId == null && row.productColorTempId == null
              : (color.id != null && row.productColorId == color.id) ||
                  (color.tempId != null && row.productColorTempId == color.tempId);
          if (sameColor && row.sizeId == size?.id) {
            existing = row;
            break;
          }
        }
        if (existing != null) {
          suggestions.add(_VariantSuggestion(
            color: color,
            size: size,
            sku: existing.sku,
            existing: existing,
            status: existing.isActive
                ? ProductVariantsKeys.alreadyExists
                : ProductVariantsKeys.reactivateExisting,
          ));
          continue;
        }
        final generated = ProductSkuGenerator.generateVariant(
          productId: widget.productId,
          modelCode: widget.modelCode,
          colorCode: color?.skuCode,
          colorIdentity: color?.id?.toString(),
          colorOrdinal: color == null ? null : widget.colors.indexOf(color) + 1,
          sizeCode: size?.code,
          sizeId: size?.id,
        );
        final unique = ProductSkuGenerator.unique(generated, usedSkus);
        usedSkus.add(unique);
        suggestions.add(_VariantSuggestion(
          color: color,
          size: size,
          sku: unique,
          status: ProductVariantsKeys.newVariant,
        ));
      }
    }
    return suggestions;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return const AppText(ProductVariantsKeys.matrixReadOnly);
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppButton(
        ProductVariantsKeys.generateVariants,
        onPressed: _openGenerator,
        variant: AppButtonVariant.primary,
      ),
    );
  }
}

class _VariantSuggestion {
  const _VariantSuggestion({
    required this.color,
    required this.size,
    required this.sku,
    required this.status,
    this.existing,
  });

  final VariantColorOption? color;
  final VariantSizeOption? size;
  final String sku;
  final VariantDraft? existing;
  final AppKey status;
}
