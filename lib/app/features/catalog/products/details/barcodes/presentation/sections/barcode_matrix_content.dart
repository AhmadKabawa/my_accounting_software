import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_cards.dart';

class BarcodeMatrixContent extends StatelessWidget {
  const BarcodeMatrixContent({
    super.key,
    required this.section,
    required this.readOnly,
    required this.noColorLabel,
    required this.noSizeLabel,
    required this.advancedVariantId,
    required this.barcodeTypes,
    required this.controllerFor,
    required this.barcodeTypeFor,
    required this.isManualType,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    required this.errorsByVariant,
    required this.onAdvancedVariantChanged,
    required this.inactiveVariants,
  });

  final ProductBarcodesSection section;
  final bool readOnly;
  final String noColorLabel;
  final String noSizeLabel;
  final int? advancedVariantId;
  final List<String> barcodeTypes;
  final TextEditingController Function(int variantId) controllerFor;
  final String Function(int variantId) barcodeTypeFor;
  final bool Function(int variantId) isManualType;
  final ValueChanged<String> Function(int variantId) onBarcodeTypeChanged;
  final ValueChanged<String> Function(int variantId) onBarcodeChanged;
  final VoidCallback Function(int variantId) onAddFactory;
  final VoidCallback Function(int variantId) onGenerateInternal;
  final Map<int, AppKey> errorsByVariant;
  final ValueChanged<int> onAdvancedVariantChanged;
  final List<ProductBarcodeVariant> inactiveVariants;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      BarcodeMatrixPanel(
        section: section,
        readOnly: readOnly,
        noColorLabel: noColorLabel,
        noSizeLabel: noSizeLabel,
      ),
      SizedBox(height: context.ui.spacing.md),
      BarcodeAdvancedPanel(
        section: section,
        advancedVariantId: advancedVariantId,
        readOnly: readOnly,
        barcodeTypes: barcodeTypes,
        controllerFor: controllerFor,
        barcodeTypeFor: barcodeTypeFor,
        isManualType: isManualType,
        onBarcodeTypeChanged: onBarcodeTypeChanged,
        onBarcodeChanged: onBarcodeChanged,
        onAddFactory: onAddFactory,
        onGenerateInternal: onGenerateInternal,
        errorsByVariant: errorsByVariant,
        onAdvancedVariantChanged: onAdvancedVariantChanged,
      ),
      SizedBox(height: context.ui.spacing.md),
      BarcodeVariantCards(
        section: section,
        variants: inactiveVariants,
        readOnly: true,
        barcodeTypes: barcodeTypes,
        controllerFor: controllerFor,
        barcodeTypeFor: barcodeTypeFor,
        isManualType: isManualType,
        onBarcodeTypeChanged: onBarcodeTypeChanged,
        onBarcodeChanged: onBarcodeChanged,
        onAddFactory: onAddFactory,
        onGenerateInternal: onGenerateInternal,
        errorsByVariant: errorsByVariant,
      ),
    ],
  );
}
