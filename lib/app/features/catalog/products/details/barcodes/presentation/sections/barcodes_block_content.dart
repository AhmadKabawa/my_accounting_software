import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';

class BarcodesBlockContent extends StatelessWidget {
  const BarcodesBlockContent({
    super.key,
    required this.section,
    required this.readOnly,
    required this.hasUnsavedVariants,
    required this.duplicateFactory,
    required this.duplicateInternal,
    required this.invalidFactory,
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
  final bool duplicateFactory;
  final bool duplicateInternal;
  final bool invalidFactory;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          ProductBarcodesKeys.barcodeMeaning,
          type: AppTextType.bodyMedium,
        ),
        SizedBox(height: context.ui.spacing.xs),
        _sourceLegend(context),
        if (hasUnsavedVariants) ...[
          SizedBox(height: context.ui.spacing.sm),
          const InlineBanner(
            messageKey: ProductBarcodesKeys.unsavedVariantsInBarcodes,
            variant: InlineBannerVariant.warning,
          ),
        ],
        if (!readOnly) ...[
          SizedBox(height: context.ui.spacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductBarcodesKeys.generateInternalForEmptyVariants,
              variant: AppButtonVariant.secondary,
              onPressed: onGenerateInternalForEmpty,
            ),
          ),
        ],
        if (bulkRequestedCount != null)
          Padding(
            padding: EdgeInsets.only(top: context.ui.spacing.xs),
            child: AppText.raw(
              bulkRequestedCount == 0
                  ? ProductBarcodesKeys.bulkNoEmptyVariants.tr(
                      context: context,
                    )
                  : ProductBarcodesKeys.bulkInternalRequested.tr(
                      context: context,
                      namedArgs: {'count': bulkRequestedCount.toString()},
                    ),
              type: AppTextType.bodySmall,
            ),
          ),
        if (duplicateFactory)
          const InlineBanner(
            messageKey: ProductBarcodesKeys.duplicateBarcode,
            variant: InlineBannerVariant.error,
          ),
        if (invalidFactory)
          const InlineBanner(
            messageKey: ProductBarcodesKeys.invalidBarcode,
            variant: InlineBannerVariant.error,
          ),
        if (duplicateInternal)
          const InlineBanner(
            messageKey: ProductBarcodesKeys.duplicateInternalBarcode,
            variant: InlineBannerVariant.error,
          ),
        if (BarcodeMatrixBinding.supports(section.variants)) ...[
          BarcodeMatrixPanel(
            section: section,
            readOnly: readOnly,
            noColorLabel: ProductBarcodesKeys.noColorAxis.tr(
              context: context,
            ),
            noSizeLabel: ProductBarcodesKeys.noSizeAxis.tr(context: context),
          ),
          SizedBox(height: context.ui.spacing.md),
          _advanced(context),
        ] else
          for (final variant in section.variants) _card(variant),
      ],
    );
  }

  Widget _sourceLegend(BuildContext context) => Wrap(
    spacing: context.ui.spacing.md,
    runSpacing: context.ui.spacing.xs,
    children: [
      _sourceLegendItem(
        context,
        AppIcons.tags,
        ProductBarcodesKeys.factorySource,
      ),
      _sourceLegendItem(
        context,
        AppIcons.scan,
        ProductBarcodesKeys.internalSource,
      ),
    ],
  );

  Widget _sourceLegendItem(
    BuildContext context,
    AppIconData icon,
    ProductBarcodesKeys label,
  ) => Tooltip(
    message: label.tr(context: context),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon),
        SizedBox(width: context.ui.spacing.xs),
        AppText(label, type: AppTextType.bodySmall),
      ],
    ),
  );

  Widget _card(ProductBarcodeVariant variant) => BarcodeVariantCard(
    section: section,
    variant: variant,
    readOnly: readOnly,
    controller: controllerFor(variant.id),
    barcodeType: barcodeTypeFor(variant.id),
    isManualType: isManualType(variant.id),
    barcodeTypes: barcodeTypes,
    onBarcodeTypeChanged: onBarcodeTypeChanged(variant.id),
    onBarcodeChanged: onBarcodeChanged(variant.id),
    onAddFactory: onAddFactory(variant.id),
    onGenerateInternal: onGenerateInternal(variant.id),
  );

  Widget _advanced(BuildContext context) {
    final selected = section.variants.firstWhere(
      (variant) => variant.id == advancedVariantId,
      orElse: () => section.variants.first,
    );
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const AppText(ProductBarcodesKeys.advancedBarcodes),
      children: [
        if (section.variants.length > 1)
          AppChipSelect<int>(
            multiple: false,
            options: [
              for (final variant in section.variants)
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
    );
  }
}
