import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/filters/sales_units_barcode_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_section_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variants_list_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_bulk_action_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_sales_units_split_button.dart';

class BarcodesBlockContent extends StatefulWidget {
  const BarcodesBlockContent({
    super.key,
    required this.section,
    this.scope,
    required this.salesUnitsQuery,
    this.salesUnitsController,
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
  final ProductDetailsScope? scope;
  final SalesUnitsQuery salesUnitsQuery;
  final SalesUnitsViewController? salesUnitsController;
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
  final Future<void> Function() onGenerateInternalForEmpty;
  final int? advancedVariantId;
  final ValueChanged<int> onAdvancedVariantChanged;

  @override
  State<BarcodesBlockContent> createState() => _BarcodesBlockContentState();
}

class _BarcodesBlockContentState extends State<BarcodesBlockContent> {
  late final TextEditingController _searchController;
  bool _showMatrix = true;

  void _showFoundBarcode(String barcode) {
    final shared = widget.salesUnitsController;
    if (shared == null) {
      _searchController.text = barcode;
    } else {
      shared.setSearch(barcode);
    }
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
    final controller = widget.salesUnitsController;
    final selectionMode = controller?.state.selectionMode ?? false;
    final selectedKeys = controller?.state.selectedRowKeys ?? const <String>{};
    final selectedIds = selectedKeys
        .where((key) => key.startsWith('id:'))
        .map((key) => int.tryParse(key.substring(3)))
        .whereType<int>()
        .toSet();
    final showMatrix = matrixAvailable &&
        !selectionMode &&
        !SalesUnitsBarcodeFilters.hasActiveFilters(widget.salesUnitsQuery);
    final query = _searchController.text.trim().toLowerCase();
    final listVariants = SalesUnitsBarcodeFilters.applyRows(
      variants: section.variants,
      entries: section.entries,
      localSearch: query,
      query: widget.salesUnitsQuery,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.scope != null) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: BarcodeSalesUnitsSplitButton(
              scope: widget.scope!,
              section: section,
              readOnly: widget.readOnly,
              onComplete: widget.onGenerateInternalForEmpty,
              onShowList: () => setState(() => _showMatrix = false),
            ),
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
        if (selectionMode && !widget.readOnly) ...[
          BarcodeBulkActionBar(
            section: section,
            controller: controller!,
            selectedKeys: selectedKeys,
            selectedIds: selectedIds,
            visibleVariants: listVariants,
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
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
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppText(
          SalesUnitsKeys.draftSaveNotice,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.onSurfaceVariant,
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
        if (showMatrix && _showMatrix)
          BarcodeMatrixContent(
            section: section,
            readOnly: widget.readOnly,
            noColorLabel: ProductBarcodesKeys.noColorAxis.tr(context: context),
            noSizeLabel: ProductBarcodesKeys.noSizeAxis.tr(context: context),
            advancedVariantId: widget.advancedVariantId,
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
            inactiveVariants: inactiveVariants,
          )
        else
          BarcodeVariantsListContent(
            searchController: _searchController,
            showSearch: controller == null,
            variants: listVariants,
            section: section,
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
            selectionMode: selectionMode,
            selectedVariantIds: selectedIds,
            onSelectionChanged: (id) {
              final next = Set<String>.from(selectedKeys);
              final key = 'id:$id';
              next.contains(key) ? next.remove(key) : next.add(key);
              controller?.setSelectedRowKeys(next);
            },
            onSearchChanged: (_) => setState(() {}),
          ),
      ],
    );
  }
}
