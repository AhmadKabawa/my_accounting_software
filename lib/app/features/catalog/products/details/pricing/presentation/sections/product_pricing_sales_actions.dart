import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_barcode_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_composer_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';

class ProductPricingSalesActions extends StatelessWidget {
  const ProductPricingSalesActions({
    super.key,
    required this.scope,
    required this.state,
    required this.canManage,
    required this.canManageCosts,
    required this.missingPriceIds,
    required this.allVariantIds,
    required this.missingPriceCount,
    required this.suggestedPriority,
  });

  final ProductDetailsScope scope;
  final ProductPricingState state;
  final bool canManage;
  final bool canManageCosts;
  final Set<int> missingPriceIds;
  final List<int> allVariantIds;
  final int missingPriceCount;
  final int suggestedPriority;

  @override
  Widget build(BuildContext context) {
    if (!canManage && !canManageCosts) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppSplitButton.raw(
        SalesUnitsKeys.completePricesCount.tr(
          context: context,
          namedArgs: {'count': missingPriceCount.toString()},
        ),
        icon: AppIcons.add,
        onPressed: canManage
            ? () => unawaited(
                showProductPricingComposer(
                  context,
                  variantIds: missingPriceIds,
                ),
              )
            : null,
        menuTooltipKey: SalesUnitsKeys.pricingToolsMenu,
        entries: [
          if (scope.canManage && !scope.readOnly)
            AppMenuEntry(
              label: SalesUnitsKeys.menuNewVariant,
              icon: AppIcons.add,
              onSelected: () => scope.navigateTo(
                const ProductDetailsLocation(tab: ProductDetailsTab.variants),
              ),
            ),
          if (canManage)
            AppMenuEntry(
              label: SalesUnitsKeys.menuPrice,
              icon: AppIcons.sale,
              onSelected: () =>
                  unawaited(showProductPricingComposer(context)),
            ),
          if (scope.canManage && !scope.readOnly)
            AppMenuEntry(
              label: SalesUnitsKeys.menuFactoryBarcode,
              icon: AppIcons.scan,
              onSelected: () => scope.navigateTo(
                const ProductDetailsLocation(
                  tab: ProductDetailsTab.details,
                  section: ProductDetailsSection.barcodes,
                ),
              ),
            ),
          if (scope.canManage && !scope.readOnly)
            AppMenuEntry(
              label: SalesUnitsKeys.menuGenerateInternal,
              icon: AppIcons.check,
              onSelected: () {},
              onSelectedAsync: () async {
                await requestSalesUnitsInternalBarcodes(context, scope);
              },
            ),
          if (canManage)
            AppMenuEntry(
              label: SalesUnitsKeys.pricingRulesTool,
              icon: AppIcons.info,
              onSelected: () {},
              onSelectedAsync: () async {
                final productId = scope.productId;
                final priceListId = state.selectedPriceList?.id;
                if (productId == null || priceListId == null) return;
                await sl<ProductPriceRuleEditor>().show(
                  context: context,
                  productId: productId,
                  priceListId: priceListId,
                  suggestedPriority: suggestedPriority,
                );
              },
            ),
          if (canManageCosts)
            AppMenuEntry(
              label: SalesUnitsKeys.menuMarketCost,
              icon: AppIcons.cash,
              enabled: state.currenciesById.isNotEmpty,
              onSelected: () {},
              onSelectedAsync: () async {
                await ProductMarketCostDialog.add(
                  context,
                  allVariantIds,
                  state.currenciesById.values.toList(),
                );
              },
            ),
          if (canManageCosts && state.baseCurrency != null)
            AppMenuEntry(
              label: SalesUnitsKeys.costCorrectionTool,
              icon: AppIcons.edit,
              onSelected: () {},
              onSelectedAsync: () async {
                await ProductPricingCostDialog.edit(
                  context,
                  allVariantIds,
                  null,
                  state.baseCurrency!,
                );
              },
            ),
          AppMenuEntry(
            label: ProductPricingKeys.showBaseCurrency,
            icon: AppIcons.cash,
            onSelected: context
                .read<ProductPricingCubit>()
                .toggleBaseCurrencyPrices,
          ),
        ],
      ),
    );
  }
}
