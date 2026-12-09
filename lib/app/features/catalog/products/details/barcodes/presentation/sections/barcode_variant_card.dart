import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

class BarcodeVariantCard extends StatelessWidget {
  const BarcodeVariantCard({
    super.key,
    required this.section,
    required this.variant,
    required this.readOnly,
    required this.controller,
    required this.barcodeType,
    required this.isManualType,
    required this.barcodeTypes,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
  });

  final ProductBarcodesSection section;
  final ProductBarcodeVariant variant;
  final bool readOnly;
  final TextEditingController controller;
  final String barcodeType;
  final bool isManualType;
  final List<String> barcodeTypes;
  final ValueChanged<String> onBarcodeTypeChanged;
  final ValueChanged<String> onBarcodeChanged;
  final VoidCallback onAddFactory;
  final VoidCallback onGenerateInternal;

  @override
  Widget build(BuildContext context) {
    final entries = section.entries
        .where((entry) => entry.variantId == variant.id)
        .toList(growable: false);
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(variant.sku, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.xs),
          for (final entry in entries) _entry(context, entry),
          if (entries.isEmpty) const AppText(ProductBarcodesKeys.noBarcodes),
          if (!readOnly) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppTextField(
              controller: controller,
              labelKey: ProductBarcodesKeys.factoryBarcodeLabel,
              textDirection: TextDirection.ltr,
              onChanged: onBarcodeChanged,
            ),
            SizedBox(height: context.ui.spacing.xs),
            Wrap(
              spacing: context.ui.spacing.xs,
              runSpacing: context.ui.spacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppText(
                  isManualType
                      ? ProductBarcodesKeys.manualTypeOverride
                      : ProductBarcodesKeys.detectedTypeLabel,
                  type: AppTextType.bodySmall,
                ),
                AppText.raw(barcodeType),
                AppButton(
                  ProductBarcodesKeys.addFactoryBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: onAddFactory,
                ),
                AppButton(
                  ProductBarcodesKeys.generateInternalBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: entries.any(
                    (entry) =>
                        entry.source == 'internal' && entry.isActive,
                  )
                      ? null
                      : onGenerateInternal,
                ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: AppText(ProductBarcodesKeys.manualTypeOverride),
              children: [
                AppChipSelect<String>(
                  multiple: false,
                  options: [
                    for (final type in barcodeTypes)
                      AppChipOption(value: type, label: type),
                  ],
                  selected: {barcodeType},
                  onChanged: (values) {
                    if (values.isNotEmpty) onBarcodeTypeChanged(values.first);
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, ProductBarcodeEntry entry) {
    final internal = entry.source == 'internal';
    final sourceKey = internal
        ? ProductBarcodesKeys.internalSource
        : ProductBarcodesKeys.factorySource;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
      child: Wrap(
        spacing: context.ui.spacing.xs,
        runSpacing: context.ui.spacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: entry.generateInternal
                    ? const AppText(ProductBarcodesKeys.pendingGeneration)
                    : AppText.raw(entry.barcode, maxLines: 1),
              ),
            ),
          ),
          Tooltip(
            message: sourceKey.tr(context: context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(internal ? AppIcons.scan : AppIcons.tags),
                SizedBox(width: context.ui.spacing.xs),
                AppText(sourceKey, type: AppTextType.bodySmall),
              ],
            ),
          ),
          AppText.raw(entry.barcodeType),
          if (entry.isPrimary && entry.isActive)
            const AppText(
              ProductBarcodesKeys.primaryBarcode,
              type: AppTextType.bodySmall,
            ),
          if (!entry.isActive)
            AppText(
              ProductBarcodesKeys.inactiveBarcode,
              type: AppTextType.bodySmall,
            ),
          if (!readOnly && entry.isActive && !entry.isPrimary)
            AppButton(
              ProductBarcodesKeys.makePrimaryBarcode,
              size: AppButtonSize.small,
              variant: AppButtonVariant.text,
              onPressed: () => section.setPrimary(
                id: entry.id,
                tempId: entry.tempId,
              ),
            ),
          if (!readOnly && entry.isActive)
            AppButton(
              ProductBarcodesKeys.deactivateBarcode,
              size: AppButtonSize.small,
              variant: AppButtonVariant.text,
              onPressed: () => section.deactivate(entry.id, entry.tempId),
            ),
        ],
      ),
    );
  }
}
