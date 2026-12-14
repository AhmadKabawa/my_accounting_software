import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_cells.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_columns.dart';

class ProductPricingVariantsSection extends StatelessWidget {
  const ProductPricingVariantsSection({
    super.key,
    required this.state,
    required this.canManage,
    required this.canViewCosts,
    required this.canManageCosts,
    required this.modelPrice,
    this.showCostsOnly = false,
    this.salesUnitsController,
    this.allRows,
  });

  final ProductPricingState state;
  final bool canManage;
  final bool canViewCosts;
  final bool canManageCosts;
  final String? modelPrice;
  final bool showCostsOnly;
  final SalesUnitsViewController? salesUnitsController;
  final List<ProductVariantPricing>? allRows;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    final list = state.selectedPriceList!;
    final sharedSelection = salesUnitsController?.state.selectionMode == true;
    final selectedIds = salesUnitsController != null
        ? sharedSelection
              ? salesUnitsController.state.selectedRowKeys
                    .map(int.tryParse)
                    .whereType<int>()
                    .toSet()
              : <int>{}
        : state.selectedVariantIds;
    final cells = ProductPricingVariantCells(state);
    final rules = {for (final rule in state.rulePrices) rule.variantId: rule};
    final rows = !showCostsOnly && state.showMissingPriceOnly
        ? state.variants.where(_hasNoPrice).toList()
        : state.variants;
    final actionRows = allRows ?? state.variants;
    final visibleIds = rows.map((row) => row.variantId).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(ProductPricingKeys.variants, type: AppTextType.titleMedium),
        SizedBox(height: context.ui.spacing.sm),
        if (!showCostsOnly)
          AppButton(
          state.showMissingPriceOnly
              ? ProductPricingKeys.clearMissingPriceFilter
              : ProductPricingKeys.filterMissingPrice,
          variant: AppButtonVariant.outlined,
          onPressed: cubit.toggleMissingPriceFilter,
        ),
        if (canManageCosts && canViewCosts && state.baseCurrency != null)
          ProductPricingCostDialogButton(state: state, rows: rows),
        if ((canManage || (showCostsOnly && canManageCosts)) && selectedIds.isNotEmpty) ...[
          SizedBox(height: context.ui.spacing.sm),
          _bulkActions(context, cubit, rows, actionRows, list, selectedIds),
        ],
        SizedBox(height: context.ui.spacing.sm),
        AppDataView<ProductVariantPricing>(
          columns: ProductPricingVariantColumns.build(
            state, cells, rules, list,
            canViewCosts: canViewCosts,
            showCostsOnly: showCostsOnly,
          ),
          rows: rows,
          rowId: (row) => row.variantId,
          loading: state.loading,
          selectedIds: selectedIds.map<Object>((id) => id).toSet(),
          onSelectionChanged: sharedSelection
              ? (ids) => salesUnitsController!.setSelectedRowKeys(
                    ids.map((id) => id.toString()).toSet(),
                  )
              : salesUnitsController == null &&
                    (canManage || (showCostsOnly && canManageCosts))
              ? (ids) => cubit.setSelectedVariantIds(ids.cast<int>())
              : null,
          rowActionsBuilder: canManage || canManageCosts
              ? (context, row) => _rowActions(context, row, rows)
              : null,
          cardBuilder: (context, row) => cells.compactCard(
            context, row, rules[row.variantId], list,
            canViewCosts: canViewCosts,
            showCostsOnly: showCostsOnly,
          ),
          emptyState: AppEmptyState(
            icon: AppIcons.products,
            titleKey: state.showMissingPriceOnly
                ? ProductPricingKeys.noMissingPriceVariants
                : ProductPricingKeys.noVariants,
            descriptionKey: ProductPricingKeys.noVariantsDescription,
          ),
        ),
      ],
    );
  }

  bool _hasNoPrice(ProductVariantPricing row) {
    final source = row.priceSource.toUpperCase();
    return source == 'NONE' || source == 'NO_PRICE' ||
        (row.effectivePrice == null && source != 'NO_RATE');
  }

  Widget _bulkActions(
    BuildContext context,
    ProductPricingCubit cubit,
    List<ProductVariantPricing> visibleRows,
    List<ProductVariantPricing> allRows,
    ProductPricingPriceList list,
    Set<int> selectedIds,
  ) => BulkActionBar(
    selectedCount: selectedIds.length,
    hiddenSelectedCount:
        selectedIds.difference(visibleRows.map((row) => row.variantId).toSet()).length,
    onClear: salesUnitsController?.clearSelection ?? cubit.clearSelection,
    clearLabelKey: ProductPricingKeys.deselect,
    pageSelectionState: selectedIds.intersection(
              visibleRows.map((row) => row.variantId).toSet(),
            ).isEmpty
        ? PageSelectionState.none
        : selectedIds.containsAll(visibleRows.map((row) => row.variantId))
            ? PageSelectionState.all
            : PageSelectionState.partial,
    onSelectPage: (select) {
      final pageIds = visibleRows.map((row) => row.variantId).toSet();
      final next = select
          ? {...selectedIds, ...pageIds}
          : selectedIds.difference(pageIds);
      if (salesUnitsController?.state.selectionMode == true) {
        salesUnitsController!.setSelectedRowKeys(
          next.map((id) => id.toString()).toSet(),
        );
      } else {
        cubit.setSelectedVariantIds(next);
      }
    },
    actions: [
      BulkAction(
        labelKey: ProductPricingKeys.setSelectedPrice,
        icon: AppIcons.edit,
        permission: const Permission('pricing.manage'),
        onRun: () => ProductPricingDialogs.editPrice(
          context, selectedIds.toList(), allRows, list,
          state.currencyDecimalPlaces, state.currencyRoundingMethod,
          state.currencyRoundingIncrement, state.exchangeRate,
          state.exchangeRateIsPriceToBase,
        ),
      ),
      BulkAction(
        labelKey: ProductPricingKeys.clearAutomatic,
        icon: AppIcons.restartAlt,
        permission: const Permission('pricing.manage'),
        onRun: () => ProductPricingDialogs.clearAutomatic(
          context, selectedIds.toList(), allRows,
        ),
      ),
      if (canManageCosts && state.baseCurrency != null)
        BulkAction(
          labelKey: ProductPricingKeys.editCost,
          icon: AppIcons.edit,
          permission: const Permission('costs.manage'),
          onRun: () => ProductPricingCostDialog.edit(
            context,
            selectedIds.toList(),
            null,
            state.baseCurrency!,
          ),
        ),
    ],
  );


  Widget _rowActions(
    BuildContext context,
    ProductVariantPricing row,
    List<ProductVariantPricing> rows,
  ) => AppRowActions(
    primary: [
      if (canManage && modelPrice != null &&
          (row.effectivePrice == null || row.priceSource.toUpperCase() == 'NONE'))
        AppRowAction(
          icon: AppIcons.copy,
          labelKey: ProductPricingKeys.copyModelPrice,
          onPressed: state.saving ? null : () => ProductPricingDialogs.copyModelPrice(
            context, row, modelPrice!, state.exchangeRate,
            state.exchangeRateIsPriceToBase,
          ),
        ),
      if (canManage)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.enterPrice,
          onPressed: state.saving ? null : () => ProductPricingDialogs.editPrice(
            context, [row.variantId], rows, state.selectedPriceList!,
            state.currencyDecimalPlaces, state.currencyRoundingMethod,
            state.currencyRoundingIncrement, state.exchangeRate,
            state.exchangeRateIsPriceToBase,
          ),
        ),
    ],
    overflow: [
      if (canManage)
        AppRowAction(
          icon: AppIcons.restartAlt,
          labelKey: ProductPricingKeys.clearAutomatic,
          onPressed: state.saving ? null : () => ProductPricingDialogs.clearAutomatic(
            context, [row.variantId], rows,
          ),
        ),
      if (canManageCosts && state.baseCurrency != null)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.editCost,
          onPressed: state.saving ? null : () => ProductPricingCostDialog.edit(
            context, [row.variantId], row.variantId, state.baseCurrency!,
          ),
        ),
    ],
  );
}

class ProductPricingCostDialogButton extends StatelessWidget {
  const ProductPricingCostDialogButton({
    super.key,
    required this.state,
    required this.rows,
  });

  final ProductPricingState state;
  final List<ProductVariantPricing> rows;

  @override
  Widget build(BuildContext context) => AppButton(
    ProductPricingKeys.editCost,
    onPressed: state.saving || state.baseCurrency == null
        ? null
        : () => ProductPricingCostDialog.edit(
            context, rows.map((row) => row.variantId).toList(),
            null, state.baseCurrency!,
          ),
    variant: AppButtonVariant.secondary,
  );
}
