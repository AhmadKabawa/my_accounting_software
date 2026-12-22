import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

class ProductPricingVariantRowActions {
  const ProductPricingVariantRowActions({
    required this.state,
    required this.scope,
    required this.controller,
    required this.canManage,
    required this.canViewCosts,
    required this.canManageCosts,
    required this.modelPrice,
  });

  final ProductPricingState state;
  final ProductDetailsScope scope;
  final SalesUnitsViewController? controller;
  final bool canManage;
  final bool canViewCosts;
  final bool canManageCosts;
  final String? modelPrice;

  void _open(SalesUnitsAction action, ProductVariantPricing row) {
    final viewController = controller;
    if (viewController == null) return;
    viewController.setSelectedRowKeys({
      SavedSalesUnitsRowKey(row.variantId).value,
    });
    scope.salesUnitsPanelOpeners[SalesUnitsTab.price]?.call(action);
  }

  Widget build(
    BuildContext context,
    ProductVariantPricing row,
    List<ProductVariantPricing> rows,
  ) {
    final primary = <AppRowAction>[];
    final overflow = <AppRowAction>[];
    if (canManage &&
        modelPrice != null &&
        (row.effectivePrice == null ||
            row.effectivePrice!.trim().isEmpty ||
            row.priceSource.toUpperCase() == 'NONE')) {
      primary.add(
        AppRowAction(
          icon: AppIcons.copy,
          labelKey: ProductPricingKeys.copyModelPrice,
          onPressed: state.saving
              ? null
              : () => _open(SalesUnitsAction.copyModelPrice, row),
        ),
      );
    }
    if (canManage) {
      primary.addAll([
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.enterPrice,
          onPressed: state.saving
              ? null
              : () => _open(SalesUnitsAction.price, row),
        ),
        AppRowAction(
          icon: AppIcons.refresh,
          labelKey: ProductPricingKeys.clearAutomatic,
          onPressed: state.saving
              ? null
              : () => _open(SalesUnitsAction.clearAutomatic, row),
        ),
      ]);
    }
    if (canManageCosts && AppConfig.workPanelCostBatch) {
      primary.add(
        AppRowAction(
          icon: AppIcons.payment,
          labelKey: ProductPricingKeys.editCost,
          onPressed: state.saving
              ? null
              : () => _open(SalesUnitsAction.accountingCost, row),
        ),
      );
    }
    if (canViewCosts && state.marketCostAvailable) {
      primary.add(
        AppRowAction(
          icon: AppIcons.info,
          labelKey: ProductPricingKeys.marketCostHistory,
          onPressed: state.saving
              ? null
              : () => _open(SalesUnitsAction.marketCostHistory, row),
        ),
      );
    }
    if (primary.isEmpty && overflow.isEmpty) return const SizedBox.shrink();
    return AppRowActions(
      singleOrMenu: true,
      primary: primary,
      overflow: overflow,
    );
  }
}
