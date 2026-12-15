import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_composer_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';

class ProductPricingSalesUnitsSplitButton extends StatelessWidget {
  const ProductPricingSalesUnitsSplitButton({
    super.key,
    required this.scope,
    required this.state,
    required this.canManage,
    required this.canViewCatalog,
    required this.canManageCosts,
    this.onPrintPriceCards,
  });

  final ProductDetailsScope scope;
  final ProductPricingState state;
  final bool canManage;
  final bool canViewCatalog;
  final bool canManageCosts;
  final VoidCallback? onPrintPriceCards;

  Set<int> get _selectedIds => scope.salesUnitsViewController?.state.selectedRowKeys
      .where((key) => key.startsWith('id:'))
      .map((key) => int.tryParse(key.substring(3)))
      .whereType<int>()
      .toSet() ?? const {};

  Future<void> _completePrices(BuildContext context, List<int> ids) async {
    final list = state.selectedPriceList;
    if (list == null || ids.isEmpty) return;
    await ProductPricingDialogs.editPrice(
      context,
      ids,
      state.variants,
      list,
      state.currencyDecimalPlaces,
      state.currencyRoundingMethod,
      state.currencyRoundingIncrement,
      state.exchangeRate,
      state.exchangeRateIsPriceToBase,
    );
  }

  Future<void> _addMarketCost(BuildContext context) async {
    final ids = _selectedIds.isNotEmpty
        ? _selectedIds.toList()
        : state.variants
            .where((row) => row.isActive)
            .map((row) => row.variantId)
            .toList();
    await ProductMarketCostDialog.add(
      context,
      ids,
      state.currenciesById.values.toList(growable: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final missingIds = state.variants
        .where(SalesUnitsPriceFilters.hasNoPrice)
        .map((row) => row.variantId)
        .toList(growable: false);
    final canManagePricing = canManage && !scope.readOnly;
    final canManageCostActions = canManageCosts && !scope.readOnly;
    final entries = <AppMenuEntry>[
      if (canManagePricing)
        AppMenuEntry(
          label: SalesUnitsKeys.completePrices,
          icon: AppIcons.sale,
          onSelected: () {},
          onSelectedAsync: () => _completePrices(context, missingIds),
          enabled: missingIds.isNotEmpty,
        ),
      if (canManageCostActions)
        AppMenuEntry(
          label: SalesUnitsKeys.addMarketCost,
          icon: AppIcons.cash,
          onSelected: () {},
          onSelectedAsync: () => _addMarketCost(context),
          enabled: state.currenciesById.isNotEmpty,
        ),
      if (onPrintPriceCards != null)
        AppMenuEntry(
          label: ProductPricingKeys.priceCards,
          icon: AppIcons.image,
          onSelected: onPrintPriceCards!,
        ),
    ];
    return AppSplitButton(
      labelKey: ProductPricingKeys.newPricing,
      icon: AppIcons.sale,
      onPressed: !canManagePricing || state.saving || state.variants.isEmpty
          ? null
          : () {
              showProductPricingComposer(context);
            },
      entries: entries,
      menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
    );
  }
}
