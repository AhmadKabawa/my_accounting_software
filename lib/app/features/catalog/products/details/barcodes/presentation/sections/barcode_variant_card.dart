import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_count_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_entry_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_factory_dialog.dart';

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
    this.errorKey,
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
  final Future<bool> Function() onAddFactory;
  final VoidCallback onGenerateInternal;
  final AppKey? errorKey;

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
          BarcodeCountLabel(
            count: entries.where((entry) => entry.isActive).length,
          ),
          if (!variant.isActive)
            const AppBadge(
              label: ProductBarcodesKeys.inactiveVariant,
              tone: AppBadgeTone.warning,
              size: AppBadgeSize.small,
            ),
          SizedBox(height: context.ui.spacing.xs),
          for (final entry in entries)
            BarcodeVariantEntryRow(
              section: section,
              entry: entry,
              readOnly: readOnly,
            ),
          if (entries.isEmpty) const AppText(ProductBarcodesKeys.noBarcodes),
          if (!readOnly) ...[
            SizedBox(height: context.ui.spacing.sm),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.sm,
              children: [
                AppButton(
                  ProductBarcodesKeys.addFactoryBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _openFactoryDialog(context),
                ),
                AppButton(
                  ProductBarcodesKeys.generateInternalBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: entries.any(
                    (entry) => entry.source == 'internal' && entry.isActive,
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


  Future<void> _openFactoryDialog(BuildContext context) =>
      BarcodeFactoryDialog.show(
        context: context,
        section: section,
        controller: controller,
        barcodeType: barcodeType,
        isManualType: isManualType,
        barcodeTypes: barcodeTypes,
        onBarcodeTypeChanged: onBarcodeTypeChanged,
        onBarcodeChanged: onBarcodeChanged,
        onAddFactory: onAddFactory,
        errorKey: errorKey,
      );

}
