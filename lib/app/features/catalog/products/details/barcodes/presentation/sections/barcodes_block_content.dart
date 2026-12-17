import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/filters/sales_units_barcode_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_section_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variants_list_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_bulk_action_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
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
  final Future<bool> Function(int variantId) onAddFactory;
  final VoidCallback Function(int variantId) onGenerateInternal;
  final Future<void> Function() onGenerateInternalForEmpty;
  final int? advancedVariantId;
  final ValueChanged<int> onAdvancedVariantChanged;

  @override
  State<BarcodesBlockContent> createState() => _BarcodesBlockContentState();
}

class _BarcodesBlockContentState extends State<BarcodesBlockContent> {
  late final TextEditingController _searchController;

  void _showFoundBarcode(String barcode) {
    final shared = widget.salesUnitsController;
    if (shared == null) {
      _searchController.text = barcode;
      setState(() {});
    } else {
      shared.setSearch(barcode);
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    widget.scope?.setSalesUnitsPrimaryAction(SalesUnitsTab.barcode, null);
    widget.scope?.salesUnitsPanelOpeners.remove(SalesUnitsTab.barcode);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final controller = widget.salesUnitsController;
    if (widget.scope != null &&
        !widget.readOnly &&
        !widget.scope!.salesUnitsPrimaryActions.containsKey(SalesUnitsTab.barcode)) {
      final scope = widget.scope!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.readOnly) return;
        scope.setSalesUnitsPrimaryAction(
          SalesUnitsTab.barcode,
          () => unawaited(widget.onGenerateInternalForEmpty()),
        );
      });
    } else if (widget.readOnly) {
      widget.scope?.setSalesUnitsPrimaryAction(SalesUnitsTab.barcode, null);
    }
    final scope = widget.scope;
    if (scope != null && !widget.readOnly) {
      final needsHeaderRefresh =
          scope.salesUnitsPanelOpeners[SalesUnitsTab.barcode] == null;
      scope.salesUnitsPanelOpeners[SalesUnitsTab.barcode] = (_) {
        scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
        scope.desktopSidePanel.value = (panelContext) => SingleChildScrollView(
          padding: EdgeInsets.all(panelContext.ui.spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BarcodeSalesUnitsSplitButton(
                scope: scope,
                section: section,
                readOnly: widget.readOnly,
                onComplete: widget.onGenerateInternalForEmpty,
                onShowList: () {},
              ),
              SizedBox(height: panelContext.ui.spacing.md),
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
            ],
          ),
        );
      };
      if (needsHeaderRefresh) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) scope.salesUnitsPrimaryActionsRevision.value++;
        });
      }
    } else if (scope != null) {
      scope.salesUnitsPanelOpeners.remove(SalesUnitsTab.barcode);
    }
    final selectionMode = controller?.state.selectionMode ?? false;
    final selectedKeys = controller?.state.selectedRowKeys ?? const <String>{};
    final selectedIds = selectedKeys
        .map(SalesUnitsRowKey.tryParse)
        .whereType<SavedSalesUnitsRowKey>()
        .map((key) => key.id)
        .toSet();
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
        AppText(
          SalesUnitsKeys.draftSaveNotice,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.onSurfaceVariant,
        ),
        BarcodeVariantsListContent(
          searchController: _searchController,
          showSearch: controller == null,
          tableController: widget.scope?.salesUnitsTableController,
          scope: widget.scope,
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
            final key = SavedSalesUnitsRowKey(id).value;
            next.contains(key) ? next.remove(key) : next.add(key);
            controller?.setSelectedRowKeys(next);
          },
          onSearchChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}
