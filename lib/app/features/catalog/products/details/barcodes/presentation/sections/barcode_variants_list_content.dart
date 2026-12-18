import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_cards.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_widths.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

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
    this.showSearch = true,
    this.tableController,
    this.scope,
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
  final Future<bool> Function(int variantId) onAddFactory;
  final VoidCallback Function(int variantId) onGenerateInternal;
  final Map<int, AppKey> errorsByVariant;
  final bool selectionMode;
  final Set<int> selectedVariantIds;
  final ValueChanged<int> onSelectionChanged;
  final ValueChanged<String> onSearchChanged;
  final bool showSearch;
  final SalesUnitsTableController? tableController;
  final ProductDetailsScope? scope;

  BarcodeVariantCard _editor(ProductBarcodeVariant variant) =>
      BarcodeVariantCard(
        section: section,
        variant: variant,
        readOnly: readOnly || !variant.isActive,
        controller: controllerFor(variant.id),
        barcodeType: barcodeTypeFor(variant.id),
        isManualType: isManualType(variant.id),
        barcodeTypes: barcodeTypes,
        onBarcodeTypeChanged: onBarcodeTypeChanged(variant.id),
        onBarcodeChanged: onBarcodeChanged(variant.id),
        onAddFactory: () => onAddFactory(variant.id),
        onGenerateInternal: onGenerateInternal(variant.id),
        useInlineFactoryForm: tableController != null,
        errorKey: errorsByVariant[variant.id],
      );

  void _openEditor(BuildContext context, SalesUnitsTableRow<Object> row) {
    final owner = scope;
    if (owner == null) return;
    final variant = row.data as ProductBarcodeVariant;
    owner.salesUnitsViewController?.closeVariantDetails();
    owner.desktopSidePanelMode.value = SalesUnitsSidePanelMode.rowEdit;
    owner.desktopSidePanel.value = (panelContext) => AppDetailsPanel(
      titleKey: ProductBarcodesKeys.manageUnitBarcodes,
      flexibleBody: true,
      closeLabelKey: SalesUnitsKeys.closeDetails,
      onClose: () {
        owner.desktopSidePanel.value = null;
        if (ModalRoute.of(panelContext) is PopupRoute)
          Navigator.of(panelContext).pop();
      },
      child: SingleChildScrollView(child: _editor(variant)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sharedController = tableController;
    if (sharedController != null) {
      final rows = [
        for (final variant in variants)
          SalesUnitsTableRow<Object>(
            key: variant.tempId == null
                ? SavedSalesUnitsRowKey(variant.id)
                : DraftSalesUnitsRowKey(variant.tempId!),
            data: variant,
            isActive: variant.isActive,
            identityLabel: [
              variant.colorName ?? '',
              variant.sizeName ?? '',
              variant.sku,
            ].where((value) => value.isNotEmpty).join(' · '),
            colorName: variant.colorName,
            sizeName: variant.sizeName,
            sku: variant.sku,
          ),
      ];
      final columnSet = SalesUnitsColumnSet<SalesUnitsTableRow<Object>>(
        identityColumn: salesUnitsIdentityColumn<Object>(),
        columns: [
          SalesUnitsColumn<SalesUnitsTableRow<Object>>(
            id: 'barcodeDetails',
            titleKey: SalesUnitsKeys.barcodeColumn,
            width: SalesUnitsColumnWidths.standard,
            controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
            displayCellBuilder: (context, row) {
              final variant = row.data as ProductBarcodeVariant;
              final entries = section.entries
                  .where(
                    (entry) => entry.variantId == variant.id && entry.isActive,
                  )
                  .toList(growable: false);
              final factoryValues = entries
                  .where((entry) => entry.source == 'factory')
                  .map((entry) => entry.barcode)
                  .where((value) => value.isNotEmpty)
                  .join(', ');
              final internalValues = entries
                  .where((entry) => entry.source == 'internal')
                  .map(
                    (entry) => entry.generateInternal
                        ? ProductBarcodesKeys.pendingGeneration.tr(
                            context: context,
                          )
                        : entry.barcode,
                  )
                  .where((value) => value.isNotEmpty)
                  .join(', ');
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(
                    '${ProductBarcodesKeys.factorySource.tr(context: context)}: ${factoryValues.isEmpty ? ProductBarcodesKeys.emptyBarcodeValue.tr(context: context) : factoryValues}',
                    type: SalesUnitsTextStyles.description,
                  ),
                  AppText.raw(
                    '${ProductBarcodesKeys.internalSource.tr(context: context)}: ${internalValues.isEmpty ? ProductBarcodesKeys.emptyBarcodeValue.tr(context: context) : internalValues}',
                    type: SalesUnitsTextStyles.description,
                  ),
                  AppText.raw(
                    ProductBarcodesKeys.barcodeCountValue.tr(
                      context: context,
                      namedArgs: {'count': entries.length.toString()},
                    ),
                    type: SalesUnitsTextStyles.description,
                  ),
                ],
              );
            },
          ),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showSearch) ...[
            AppTextField(
              controller: searchController,
              labelKey: ProductBarcodesKeys.searchVariants,
              onChanged: onSearchChanged,
            ),
            SizedBox(height: context.ui.spacing.md),
          ],
          SalesUnitsTable<SalesUnitsTableRow<Object>>(
            tab: SalesUnitsTab.barcode,
            columnSet: columnSet,
            rows: rows,
            rowKeyFor: (row) => row.key,
            controller: sharedController,
            emptyState: AppText(
              section.variants.isEmpty
                  ? ProductBarcodesKeys.noVariants
                  : ProductBarcodesKeys.noSearchResults,
            ),
            loading: section.loading,
            errorState: section.failed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const InlineBanner(
                        messageKey: ProductBarcodesKeys.loadFailed,
                        variant: InlineBannerVariant.error,
                      ),
                      AppButton(
                        ProductBarcodesKeys.retry,
                        size: AppButtonSize.small,
                        onPressed: section.load,
                      ),
                    ],
                  )
                : null,
            selectionEnabled: !readOnly,

            onRowTap: (row) => _openEditor(context, row),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showSearch) ...[
          AppTextField(
            controller: searchController,
            labelKey: ProductBarcodesKeys.searchVariants,
            onChanged: onSearchChanged,
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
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
}
