import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_cards.dart';

class BarcodeVariantsListContent extends StatelessWidget {
  const BarcodeVariantsListContent({
    super.key,
    required this.searchController,
    required this.variants,
    required this.section,
    required this.readOnly,
    required this.barcodeTypes,
    required this.controllerFor,
    required this.barcodeTypeFor,
    required this.isManualType,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    required this.errorsByVariant,
    required this.selectionMode,
    required this.selectedVariantIds,
    required this.onSelectionChanged,
    required this.onSearchChanged,
  });

  final TextEditingController searchController;
  final List<ProductBarcodeVariant> variants;
  final ProductBarcodesSection section;
  final bool readOnly;
  final List<String> barcodeTypes;
  final TextEditingController Function(int variantId) controllerFor;
  final String Function(int variantId) barcodeTypeFor;
  final bool Function(int variantId) isManualType;
  final ValueChanged<String> Function(int variantId) onBarcodeTypeChanged;
  final ValueChanged<String> Function(int variantId) onBarcodeChanged;
  final VoidCallback Function(int variantId) onAddFactory;
  final VoidCallback Function(int variantId) onGenerateInternal;
  final Map<int, AppKey> errorsByVariant;
  final bool selectionMode;
  final Set<int> selectedVariantIds;
  final ValueChanged<int> onSelectionChanged;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        controller: searchController,
        labelKey: ProductBarcodesKeys.searchVariants,
        onChanged: onSearchChanged,
      ),
      SizedBox(height: context.ui.spacing.md),
      if (variants.isEmpty)
        const AppText(ProductBarcodesKeys.noSearchResults)
      else
        BarcodeVariantCards(
          section: section,
          variants: variants,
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
          selectionMode: selectionMode,
          selectedVariantIds: selectedVariantIds,
          onSelectionChanged: onSelectionChanged,
        ),
    ],
  );
}
