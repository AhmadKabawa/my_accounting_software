import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

class BarcodeVariantCards extends StatelessWidget {
  const BarcodeVariantCards({
    super.key,
    required this.section,
    required this.variants,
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
    this.selectionMode = false,
    this.selectedVariantIds = const {},
    this.onSelectionChanged,
  });

  final ProductBarcodesSection section;
  final List<ProductBarcodeVariant> variants;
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
  final ValueChanged<int>? onSelectionChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final variant in variants) ...[
        if (selectionMode)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppIconButton(
              selectedVariantIds.contains(variant.id)
                  ? AppIcons.check
                  : AppIcons.checklist,
              tooltipKey: selectedVariantIds.contains(variant.id)
                  ? SalesUnitsKeys.finishSelection
                  : SalesUnitsKeys.selectRows,
              variant: selectedVariantIds.contains(variant.id)
                  ? AppButtonVariant.secondary
                  : AppButtonVariant.text,
              onPressed: () => onSelectionChanged?.call(variant.id),
            ),
          ),
          SizedBox(height: context.ui.spacing.xs),
        _card(
          section,
          variant,
          readOnly || !variant.isActive,
          barcodeTypes,
          controllerFor,
          barcodeTypeFor,
          isManualType,
          onBarcodeTypeChanged,
          onBarcodeChanged,
          onAddFactory,
          onGenerateInternal,
          errorsByVariant,
        ),
      ],
    ],
  );
}

class BarcodeAdvancedPanel extends StatelessWidget {
  const BarcodeAdvancedPanel({
    super.key,
    required this.section,
    required this.advancedVariantId,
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
    required this.onAdvancedVariantChanged,
  });

  final ProductBarcodesSection section;
  final int? advancedVariantId;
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
  final ValueChanged<int> onAdvancedVariantChanged;

  @override
  Widget build(BuildContext context) {
    final activeVariants = section.activeVariants;
    if (activeVariants.isEmpty) return const SizedBox.shrink();
    final selected = activeVariants.firstWhere(
      (variant) => variant.id == advancedVariantId,
      orElse: () => activeVariants.first,
    );
    return AppCollapsible(
      header: const AppText(ProductBarcodesKeys.manageUnitBarcodes),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (activeVariants.length > 1)
            AppChipSelect<int>(
              multiple: false,
              options: [
                for (final variant in activeVariants)
                  AppChipOption(value: variant.id, label: variant.sku),
              ],
              selected: {selected.id},
              onChanged: (value) {
                if (value.isNotEmpty) onAdvancedVariantChanged(value.first);
              },
            ),
          SizedBox(height: context.ui.spacing.sm),
          _card(section, selected, readOnly, barcodeTypes, controllerFor,
              barcodeTypeFor, isManualType, onBarcodeTypeChanged,
              onBarcodeChanged, onAddFactory, onGenerateInternal,
              errorsByVariant),
        ],
      ),
    );
  }
}

Widget _card(
  ProductBarcodesSection section,
  ProductBarcodeVariant variant,
  bool readOnly,
  List<String> barcodeTypes,
  TextEditingController Function(int variantId) controllerFor,
  String Function(int variantId) barcodeTypeFor,
  bool Function(int variantId) isManualType,
  ValueChanged<String> Function(int variantId) onBarcodeTypeChanged,
  ValueChanged<String> Function(int variantId) onBarcodeChanged,
  VoidCallback Function(int variantId) onAddFactory,
  VoidCallback Function(int variantId) onGenerateInternal,
  Map<int, AppKey> errorsByVariant,
) => BarcodeVariantCard(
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
  errorKey: errorsByVariant[variant.id],
);
