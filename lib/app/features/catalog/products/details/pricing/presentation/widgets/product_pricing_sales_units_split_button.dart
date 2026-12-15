import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';

class ProductPricingSalesUnitsSplitButton extends StatelessWidget {
  const ProductPricingSalesUnitsSplitButton({
    super.key,
    required this.scope,
    required this.state,
    required this.canManage,
    required this.canViewCatalog,
    required this.canManageCosts,
  });

  final ProductDetailsScope scope;
  final ProductPricingState state;
  final bool canManage;
  final bool canViewCatalog;
  final bool canManageCosts;

  Set<int> get _selectedIds => scope.salesUnitsViewController?.state.selectedRowKeys
      .where((key) => key.startsWith('id:'))
      .map((key) => int.tryParse(key.substring(3)))
      .whereType<int>()
      .toSet() ?? const {};

  void _openTab(SalesUnitsTab tab) {
    scope.navigateTo(ProductDetailsSalesTabsMapper.locationForTab(tab));
  }

  Future<void> _generateInternal(BuildContext context) async {
    final manager = scope.barcodeManager;
    if (manager == null) return;
    if (!manager.isDirty) await manager.load();
    if (!context.mounted) return;
    final selected = _selectedIds;
    final candidates = selected.isNotEmpty
        ? selected
        : state.variants
            .where((row) => row.isActive)
            .map((row) => row.variantId)
            .toSet();
    final targets = candidates
        .where((id) => !manager.hasActivePrimary(id))
        .toSet();
    if (targets.isEmpty) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: SalesUnitsKeys.confirmBulkBarcodeTitle,
      messageKey: SalesUnitsKeys.confirmBulkBarcodeMessage,
      messageArgs: {'count': targets.length.toString()},
      severity: ConfirmDialogSeverity.warning,
      impactKeys: [SalesUnitsKeys.confirmBulkBarcodeImpact],
    );
    if (!confirmed || !context.mounted) return;
    for (final id in targets) {
      manager.useInternalAsPrimary(id);
    }
  }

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
    final canManageCatalog =
        canViewCatalog && scope.canManage && !scope.readOnly;
    final canManageCostActions = canManageCosts && !scope.readOnly;
    final entries = <AppMenuEntry>[
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.addNewVariant,
          icon: AppIcons.add,
          onSelected: () => _openTab(SalesUnitsTab.variants),
        ),
      if (canManagePricing)
        AppMenuEntry(
          label: ProductPricingKeys.newPricing,
          icon: AppIcons.sale,
          onSelected: () {},
          onSelectedAsync: () => showProductPricingComposer(context),
        ),
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.scanFactoryBarcode,
          icon: AppIcons.scan,
          onSelected: () => _openTab(SalesUnitsTab.barcode),
        ),
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.generateInternalBarcode,
          icon: AppIcons.check,
          onSelected: () {},
          onSelectedAsync: () => _generateInternal(context),
        ),
      if (canManageCostActions)
        AppMenuEntry(
          label: SalesUnitsKeys.addMarketCost,
          icon: AppIcons.cash,
          onSelected: () {},
          onSelectedAsync: () => _addMarketCost(context),
          enabled: state.currenciesById.isNotEmpty,
        ),
    ];
    final label = SalesUnitsKeys.completePricesCount.tr(
      context: context,
      namedArgs: {'count': missingIds.length.toString()},
    );
    return AppSplitButton.raw(
      label,
      icon: AppIcons.sale,
      onPressed: !canManagePricing || missingIds.isEmpty
          ? null
          : () => _completePrices(context, missingIds),
      entries: entries,
      menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
    );
  }
}
