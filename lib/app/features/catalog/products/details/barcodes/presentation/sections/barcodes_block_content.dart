import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_publish_keys.dart';

class BarcodesBlockContent extends StatelessWidget {
  const BarcodesBlockContent({
    super.key,
    required this.section,
    required this.readOnly,
    required this.hasUnsavedVariants,
    required this.errorsByVariant,
    required this.isSaving,
    required this.onSave,
    required this.bulkRequestedCount,
    required this.barcodeTypes,
    required this.controllerFor,
    required this.barcodeTypeFor,
    required this.isManualType,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    required this.onGenerateInternalForEmpty,
    required this.advancedVariantId,
    required this.onAdvancedVariantChanged,
  });

  final ProductBarcodesSection section;
  final bool readOnly;
  final bool hasUnsavedVariants;
  final Map<int, AppKey> errorsByVariant;
  final bool isSaving;
  final Future<void> Function()? onSave;
  final int? bulkRequestedCount;
  final List<String> barcodeTypes;
  final TextEditingController Function(int variantId) controllerFor;
  final String Function(int variantId) barcodeTypeFor;
  final bool Function(int variantId) isManualType;
  final ValueChanged<String> Function(int variantId) onBarcodeTypeChanged;
  final ValueChanged<String> Function(int variantId) onBarcodeChanged;
  final VoidCallback Function(int variantId) onAddFactory;
  final VoidCallback Function(int variantId) onGenerateInternal;
  final VoidCallback onGenerateInternalForEmpty;
  final int? advancedVariantId;
  final ValueChanged<int> onAdvancedVariantChanged;

  @override
  Widget build(BuildContext context) {
    final activeVariants = section.activeVariants;
    final inactiveVariants = section.variants
        .where((variant) => !variant.isActive)
        .toList(growable: false);
    return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (hasUnsavedVariants) ...[
        const InlineBanner(
          messageKey: ProductBarcodesKeys.unsavedVariantsInBarcodes,
          variant: InlineBannerVariant.warning,
        ),
        SizedBox(height: context.ui.spacing.xs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            ProductPublishKeys.saveNow,
            isLoading: isSaving,
            onPressed: isSaving || onSave == null ? null : () => onSave!(),
          ),
        ),
      ],
      if (!readOnly) ...[
        SizedBox(height: context.ui.spacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            ProductBarcodesKeys.generateInternalForEmptyVariants,
            variant: AppButtonVariant.secondary,
            onPressed: activeVariants.isEmpty ? null : onGenerateInternalForEmpty,
          ),
        ),
      ],
      if (bulkRequestedCount != null)
        Padding(
          padding: EdgeInsets.only(top: context.ui.spacing.xs),
          child: AppText.raw(
            bulkRequestedCount == 0
                ? ProductBarcodesKeys.bulkNoEmptyVariants.tr(context: context)
                : ProductBarcodesKeys.bulkInternalRequested.tr(
                    context: context,
                    namedArgs: {'count': bulkRequestedCount.toString()},
                  ),
            type: AppTextType.bodySmall,
          ),
        ),
      if (BarcodeMatrixBinding.supports(activeVariants)) ...[
        BarcodeMatrixPanel(
          section: section,
          readOnly: readOnly,
          noColorLabel: ProductBarcodesKeys.noColorAxis.tr(context: context),
          noSizeLabel: ProductBarcodesKeys.noSizeAxis.tr(context: context),
        ),
        SizedBox(height: context.ui.spacing.md),
        _advanced(context),
        for (final variant in inactiveVariants) _card(variant, readOnly: true),
      ] else
        for (final variant in section.variants)
          _card(variant, readOnly: readOnly || !variant.isActive),
    ],
  );
  }

  Widget _card(ProductBarcodeVariant variant, {bool? readOnly}) => BarcodeVariantCard(
    section: section,
    variant: variant,
    readOnly: readOnly ?? this.readOnly,
    controller: controllerFor(variant.id),
    barcodeType: barcodeTypeFor(variant.id),
    isManualType: isManualType(variant.id),
    barcodeTypes: barcodeTypes,
    onBarcodeTypeChanged: onBarcodeTypeChanged(variant.id),
    onBarcodeChanged: onBarcodeChanged(variant.id),
    onAddFactory: onAddFactory(variant.id),
    onGenerateInternal: onGenerateInternal(variant.id),
    errorKey: errorsByVariant[variant.id],
  );

  Widget _advanced(BuildContext context) {
    final selected = section.activeVariants.firstWhere(
      (variant) => variant.id == advancedVariantId,
      orElse: () => section.activeVariants.first,
    );
    return AppCollapsible(
      header: const AppText(ProductBarcodesKeys.manageUnitBarcodes),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (section.activeVariants.length > 1)
            AppChipSelect<int>(
              multiple: false,
              options: [
                for (final variant in section.activeVariants)
                  AppChipOption(value: variant.id, label: variant.sku),
              ],
              selected: {selected.id},
              onChanged: (value) {
                if (value.isNotEmpty) onAdvancedVariantChanged(value.first);
              },
            ),
          SizedBox(height: context.ui.spacing.sm),
          _card(selected),
        ],
      ),
    );
  }
}
