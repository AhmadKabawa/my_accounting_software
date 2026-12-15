import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_history_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingVariantRowActions {
  const ProductPricingVariantRowActions({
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

  Widget build(
    BuildContext context,
    ProductVariantPricing row,
    List<ProductVariantPricing> rows,
  ) => AppRowActions(
    primary: [
      if (canManage &&
          modelPrice != null &&
          (row.effectivePrice == null || row.priceSource.toUpperCase() == 'NONE'))
        AppRowAction(
          icon: AppIcons.copy,
          labelKey: ProductPricingKeys.copyModelPrice,
          onPressed: state.saving
              ? null
              : () => ProductPricingDialogs.copyModelPrice(
                    context,
                    row,
                    modelPrice!,
                    state.exchangeRate,
                    state.exchangeRateIsPriceToBase,
                  ),
        ),
      if (canManage)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.enterPrice,
          onPressed: state.saving
              ? null
              : () => ProductPricingDialogs.editPrice(
                    context,
                    [row.variantId],
                    rows,
                    state.selectedPriceList!,
                    state.currencyDecimalPlaces,
                    state.currencyRoundingMethod,
                    state.currencyRoundingIncrement,
                    state.exchangeRate,
                    state.exchangeRateIsPriceToBase,
                  ),
        ),
    ],
    overflow: [
      if (canManage)
        AppRowAction(
          icon: AppIcons.restartAlt,
          labelKey: ProductPricingKeys.clearAutomatic,
          onPressed: state.saving
              ? null
              : () => ProductPricingDialogs.clearAutomatic(
                    context,
                    [row.variantId],
                    rows,
                  ),
        ),
      if (canManageCosts && state.baseCurrency != null)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.editCost,
          onPressed: state.saving
              ? null
              : () => ProductPricingCostDialog.edit(
                    context,
                    [row.variantId],
                    row.variantId,
                    state.baseCurrency!,
                  ),
        ),
      if (canViewCosts && state.marketCostAvailable)
        AppRowAction(
          icon: AppIcons.optionSets,
          labelKey: ProductPricingKeys.marketCostHistory,
          onPressed: state.saving
              ? null
              : () => ProductMarketCostHistoryDialog.show(context, row.variantId),
        ),
    ],
  );
}
