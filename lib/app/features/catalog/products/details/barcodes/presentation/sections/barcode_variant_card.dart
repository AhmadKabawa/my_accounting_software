import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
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
    required this.barcodeTypes,
    required this.onBarcodeTypeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
  });

  final ProductBarcodesSection section;
  final ProductBarcodeVariant variant;
  final bool readOnly;
  final TextEditingController controller;
  final String barcodeType;
  final List<String> barcodeTypes;
  final ValueChanged<String> onBarcodeTypeChanged;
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
          for (final entry in entries)
            Padding(
              padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
              child: Wrap(
                spacing: context.ui.spacing.xs,
                runSpacing: context.ui.spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) => ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth,
                      ),
                      child: entry.generateInternal
                          ? const AppText(ProductBarcodesKeys.pendingGeneration)
                          : Text(
                              entry.barcode,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ),
                  AppText(
                    entry.source == 'internal'
                        ? ProductBarcodesKeys.internalSource
                        : ProductBarcodesKeys.factorySource,
                    type: AppTextType.bodySmall,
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
                      onPressed: () =>
                          section.deactivate(entry.id, entry.tempId),
                    ),
                ],
              ),
            ),
          if (entries.isEmpty) const AppText(ProductBarcodesKeys.noBarcodes),
          if (!readOnly) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppTextField(
              controller: controller,
              labelKey: ProductBarcodesKeys.factoryBarcodeLabel,
              textDirection: TextDirection.ltr,
            ),
            SizedBox(height: context.ui.spacing.xs),
            Wrap(
              spacing: context.ui.spacing.xs,
              runSpacing: context.ui.spacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppText(
                  ProductBarcodesKeys.barcodeTypeLabel,
                  type: AppTextType.bodySmall,
                ),
                DropdownButton<String>(
                  value: barcodeType,
                  items: [
                    for (final type in barcodeTypes)
                      DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) onBarcodeTypeChanged(value);
                  },
                ),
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
          ],
        ],
      ),
    );
  }
}
