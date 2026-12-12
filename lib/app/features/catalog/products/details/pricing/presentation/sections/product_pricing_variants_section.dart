import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_cells.dart';

class ProductPricingVariantsSection extends StatelessWidget {
  const ProductPricingVariantsSection({
    super.key,
    required this.state,
    required this.canManage,
    required this.canViewCosts,
    required this.canManageCosts,
    required this.modelPrice,
  });

  final ProductPricingState state;
  final bool canManage;
  final bool canViewCosts;
  final bool canManageCosts;
  final String? modelPrice;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    final list = state.selectedPriceList!;
    final cells = ProductPricingVariantCells(state);
    final rules = {for (final rule in state.rulePrices) rule.variantId: rule};
    final rows = state.variants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(ProductPricingKeys.variants, type: AppTextType.titleMedium),
        if (canManageCosts && canViewCosts && state.baseCurrency != null)
          ProductPricingCostDialogButton(state: state, rows: rows),
        if (canManage && state.selectedVariantIds.isNotEmpty)
          _bulkActions(context, cubit, rows, list),
        AppDataView<ProductVariantPricing>(
          columns: _columns(context, cells, rules, list),
          rows: rows,
          rowId: (row) => row.variantId,
          loading: state.loading,
          selectedIds: state.selectedVariantIds.map<Object>((id) => id).toSet(),
          onSelectionChanged: canManage
              ? (ids) => cubit.setSelectedVariantIds(ids.cast<int>())
              : null,
          rowActionsBuilder: canManage || canManageCosts
              ? (context, row) => _rowActions(context, row, rows)
              : null,
          cardBuilder: (context, row) => cells.compactCard(
            context, row, rules[row.variantId], list,
            canViewCosts: canViewCosts,
          ),
          emptyState: AppEmptyState(
            icon: AppIcons.products,
            titleKey: ProductPricingKeys.noVariants,
            descriptionKey: ProductPricingKeys.noVariantsDescription,
          ),
        ),
      ],
    );
  }

  Widget _bulkActions(
    BuildContext context,
    ProductPricingCubit cubit,
    List<ProductVariantPricing> rows,
    ProductPricingPriceList list,
  ) => BulkActionBar(
    selectedCount: state.selectedVariantIds.length,
    onClear: cubit.clearSelection,
    clearLabelKey: ProductPricingKeys.deselect,
    pageSelectionState: state.selectedVariantIds.isEmpty
        ? PageSelectionState.none
        : state.selectedVariantIds.length >= rows.length
            ? PageSelectionState.all
            : PageSelectionState.partial,
    onSelectPage: (select) => cubit.setSelectedVariantIds(
      select ? rows.map((row) => row.variantId).toSet() : <int>{},
    ),
    actions: [
      BulkAction(
        labelKey: ProductPricingKeys.setSelectedPrice,
        icon: AppIcons.edit,
        permission: const Permission('pricing.manage'),
        onRun: () => ProductPricingDialogs.editPrice(
          context, state.selectedVariantIds.toList(), rows, list,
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
          context, state.selectedVariantIds.toList(), rows,
        ),
      ),
    ],
  );

  List<DataTableColumn<ProductVariantPricing>> _columns(
    BuildContext context,
    ProductPricingVariantCells cells,
    Map<int, ProductRulePricing> rules,
    ProductPricingPriceList list,
  ) => [
    DataTableColumn(
      labelKey: ProductPricingKeys.variants,
      priority: DataTableColumnPriority.primary,
      cellBuilder: (context, row) => cells.identity(context, row),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.price,
      cellBuilder: (context, row) => cells.effectivePrice(context, row, list),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.rulePrice,
      cellBuilder: (context, row) => cells.rulePrice(
        context, rules[row.variantId], list,
      ),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.ruleDifference,
      cellBuilder: (context, row) => cells.difference(
        context, row, rules[row.variantId], list,
      ),
    ),
    if (canViewCosts) ...[
      DataTableColumn(
        labelKey: ProductPricingKeys.averageCost,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => cells.ltr(
          ProductPricingFormatters.formatLookupMoney(
            context, row.averageCost, state.baseCurrency,
          ),
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.lastPurchaseCost,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => cells.ltr(
          ProductPricingFormatters.formatLookupMoney(
            context, row.lastPurchaseCost, state.baseCurrency,
          ),
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.margin,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => cells.ltr(
          ProductPricingFormatters.formatMargin(context, row.profitMargin),
        ),
      ),
    ],
  ];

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
