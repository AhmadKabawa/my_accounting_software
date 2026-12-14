import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/filters/sales_units_barcode_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_section_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_cards.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

class BarcodesBlockContent extends StatefulWidget {
  const BarcodesBlockContent({
    super.key,
    required this.section,
    required this.salesUnitsQuery,
    this.variantNameFor,
    this.sizeSortOrderFor,
    this.productName,
    this.scanBarBuilder,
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
  final SalesUnitsQuery salesUnitsQuery;
  final String? Function(int variantId)? variantNameFor;
  final int? Function(int variantId)? sizeSortOrderFor;
  final String? productName;
  final Widget Function(ValueChanged<String> onFoundHere)? scanBarBuilder;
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
  State<BarcodesBlockContent> createState() => _BarcodesBlockContentState();
}

class _BarcodesBlockContentState extends State<BarcodesBlockContent> {
  late final TextEditingController _searchController;
  bool _showMatrix = true;

  void _showFoundBarcode(String barcode) {
    _searchController.text = barcode;
    setState(() => _showMatrix = false);
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final activeVariants = section.activeVariants;
    final inactiveVariants = section.variants
        .where((variant) => !variant.isActive)
        .toList(growable: false);
    final matrixAvailable = BarcodeMatrixBinding.supports(activeVariants);
    final showMatrix = matrixAvailable &&
        !SalesUnitsBarcodeFilters.hasActiveFilters(widget.salesUnitsQuery);
    final query = _searchController.text.trim().toLowerCase();
    final listVariants = section.variants
        .where(
          (variant) => SalesUnitsBarcodeFilters.matches(
            variant: variant,
            entries: section.entries,
            localSearch: query,
            query: widget.salesUnitsQuery,
          ),
        )
        .toList();

    listVariants.sort((a, b) {
      for (final sort in widget.salesUnitsQuery.sorts) {
        final aHasPrimary = section.entries.any(
          (entry) =>
              entry.variantId == a.id && entry.isActive && entry.isPrimary,
        );
        final bHasPrimary = section.entries.any(
          (entry) =>
              entry.variantId == b.id && entry.isActive && entry.isPrimary,
        );
        final aSizeOrder = widget.sizeSortOrderFor?.call(a.id);
        final bSizeOrder = widget.sizeSortOrderFor?.call(b.id);
        final comparison = switch (sort.key) {
          SalesUnitsSortKeys.color =>
            (a.colorName ?? '').toLowerCase().compareTo(
              (b.colorName ?? '').toLowerCase(),
            ),
          SalesUnitsSortKeys.size =>
            aSizeOrder != null && bSizeOrder != null
                ? aSizeOrder.compareTo(bSizeOrder)
                : (a.sizeName ?? '').toLowerCase().compareTo(
                    (b.sizeName ?? '').toLowerCase(),
                  ),
          SalesUnitsSortKeys.sku =>
            a.sku.toLowerCase().compareTo(b.sku.toLowerCase()),
          SalesUnitsSortKeys.status =>
            (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1),
          SalesUnitsSortKeys.missingFirst =>
            (aHasPrimary ? 1 : 0).compareTo(bHasPrimary ? 1 : 0),
          _ => 0,
        };
        if (comparison != 0) {
          return sort.ascending ? comparison : -comparison;
        }
      }
      return 0;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BarcodeSectionActions(
          section: section,
          productName: widget.productName,
          scanBarBuilder: widget.scanBarBuilder,
          onFoundBarcode: _showFoundBarcode,
          hasUnsavedVariants: widget.hasUnsavedVariants,
          isSaving: widget.isSaving,
          onSave: widget.onSave,
          readOnly: widget.readOnly,
          bulkRequestedCount: widget.bulkRequestedCount,
          onGenerateInternalForEmpty: widget.onGenerateInternalForEmpty,
        ),
        if (showMatrix) ...[
          SizedBox(height: context.ui.spacing.sm),
          AppChipSelect<bool>(
            multiple: false,
            options: [
              AppChipOption(
                value: true,
                label: ProductBarcodesKeys.matrixView.tr(context: context),
              ),
              AppChipOption(
                value: false,
                label: ProductBarcodesKeys.listView.tr(context: context),
              ),
            ],
            selected: {_showMatrix},
            onChanged: (value) {
              if (value.isNotEmpty) setState(() => _showMatrix = value.first);
            },
          ),
        ],
        if (showMatrix && _showMatrix) ...[
          SizedBox(height: context.ui.spacing.sm),
          BarcodeMatrixPanel(
            section: section,
            readOnly: widget.readOnly,
            noColorLabel: ProductBarcodesKeys.noColorAxis.tr(context: context),
            noSizeLabel: ProductBarcodesKeys.noSizeAxis.tr(context: context),
          ),
          SizedBox(height: context.ui.spacing.md),
          BarcodeAdvancedPanel(
            section: section,
            advancedVariantId: widget.advancedVariantId,
            readOnly: widget.readOnly,
            barcodeTypes: widget.barcodeTypes,
            controllerFor: widget.controllerFor,
            barcodeTypeFor: widget.barcodeTypeFor,
            isManualType: widget.isManualType,
            onBarcodeTypeChanged: widget.onBarcodeTypeChanged,
            onBarcodeChanged: widget.onBarcodeChanged,
            onAddFactory: widget.onAddFactory,
            onGenerateInternal: widget.onGenerateInternal,
            errorsByVariant: widget.errorsByVariant,
            onAdvancedVariantChanged: widget.onAdvancedVariantChanged,
          ),
          BarcodeVariantCards(
            section: section,
            variants: inactiveVariants,
            readOnly: true,
            barcodeTypes: widget.barcodeTypes,
            controllerFor: widget.controllerFor,
            barcodeTypeFor: widget.barcodeTypeFor,
            isManualType: widget.isManualType,
            onBarcodeTypeChanged: widget.onBarcodeTypeChanged,
            onBarcodeChanged: widget.onBarcodeChanged,
            onAddFactory: widget.onAddFactory,
            onGenerateInternal: widget.onGenerateInternal,
            errorsByVariant: widget.errorsByVariant,
          ),
        ] else ...[
          SizedBox(height: context.ui.spacing.sm),
          AppTextField(
            controller: _searchController,
            labelKey: ProductBarcodesKeys.searchVariants,
            onChanged: (_) => setState(() {}),
          ),
          if (listVariants.isEmpty)
            const AppText(ProductBarcodesKeys.noSearchResults)
          else
            BarcodeVariantCards(
              section: section,
              variants: listVariants,
              readOnly: widget.readOnly,
              barcodeTypes: widget.barcodeTypes,
              controllerFor: widget.controllerFor,
              barcodeTypeFor: widget.barcodeTypeFor,
              isManualType: widget.isManualType,
              onBarcodeTypeChanged: widget.onBarcodeTypeChanged,
              onBarcodeChanged: widget.onBarcodeChanged,
              onAddFactory: widget.onAddFactory,
              onGenerateInternal: widget.onGenerateInternal,
              errorsByVariant: widget.errorsByVariant,
            ),
        ],
      ],
    );
  }
}
