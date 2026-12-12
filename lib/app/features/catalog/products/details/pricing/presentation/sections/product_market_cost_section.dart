import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductMarketCostSection extends StatelessWidget {
  const ProductMarketCostSection({super.key, required this.state, required this.canManage});
  final ProductPricingState state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    if (!state.marketCostAvailable) {
      return const InlineBanner(messageKey: ProductPricingKeys.marketCostUnavailable, variant: InlineBannerVariant.info);
    }
    final allCurrencies = state.currenciesById.values.toList();
    final baseCurrency = state.baseCurrency;
    final eligibleCurrencyIds = <int>{};
    if (baseCurrency != null) {
      eligibleCurrencyIds.add(baseCurrency.id);
      final now = DateTime.now().toUtc();
      for (final rate in state.approvedExchangeRates) {
        if (rate.rateDate.toUtc().isAfter(now)) continue;
        if (rate.fromCurrencyId == baseCurrency.id) eligibleCurrencyIds.add(rate.toCurrencyId);
        if (rate.toCurrencyId == baseCurrency.id) eligibleCurrencyIds.add(rate.fromCurrencyId);
      }
    }
    final currencies = allCurrencies.where((currency) => eligibleCurrencyIds.contains(currency.id)).toList()
      ..sort((a,b) => a.code.compareTo(b.code));
    final hasCurrenciesWithoutRate = allCurrencies.any((currency) => !eligibleCurrencyIds.contains(currency.id));
    final costs = {for (final item in state.marketCosts) item.variantId: item};
    final colors = state.variants.map((row) => row.colorName).whereType<String>().toSet().toList()..sort();
    final sizes = state.variants.map((row) => row.sizeName).whereType<String>().toSet().toList()..sort();
    final rules = {for (final rule in state.rulePrices) rule.variantId: rule};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(ProductPricingKeys.marketCost, type: AppTextType.titleMedium),
        const AppText(ProductPricingKeys.marketCostDescription),
        if (canManage && hasCurrenciesWithoutRate)
          const InlineBanner(messageKey: ProductPricingKeys.marketCostNoRate, variant: InlineBannerVariant.warning),
        if (canManage && currencies.isNotEmpty)
          Wrap(
            spacing: AppSpacing.sm.of(context),
            runSpacing: AppSpacing.xs.of(context),
            children: [
              AppButton(ProductPricingKeys.addMarketCost,
                onPressed: state.saving ? null : () => ProductMarketCostDialog.add(
                  context, state.variants.map((row) => row.variantId).toList(), currencies),
                variant: AppButtonVariant.secondary),
              if (state.selectedVariantIds.isNotEmpty)
                AppButton.raw(ProductPricingKeys.marketCostSelected.tr(context: context,
                  namedArgs: {'count': state.selectedVariantIds.length.toString()}),
                  onPressed: state.saving ? null : () => ProductMarketCostDialog.add(
                    context, state.selectedVariantIds.toList(), currencies),
                  variant: AppButtonVariant.secondary),
              for (final color in colors)
                AppButton.raw(ProductPricingKeys.marketCostColor.tr(context: context,namedArgs: {'name': color}),
                  onPressed: state.saving ? null : () => ProductMarketCostDialog.add(context,
                    state.variants.where((row)=>row.colorName==color).map((row)=>row.variantId).toList(),currencies),
                  variant: AppButtonVariant.outlined),
              for (final size in sizes)
                AppButton.raw(ProductPricingKeys.marketCostSize.tr(context: context,namedArgs: {'name': size}),
                  onPressed: state.saving ? null : () => ProductMarketCostDialog.add(context,
                    state.variants.where((row)=>row.sizeName==size).map((row)=>row.variantId).toList(),currencies),
                  variant: AppButtonVariant.outlined),
            ],
          ),
        for (final row in state.variants) ...[
          AppText.raw('${row.colorName ?? ''} · ${row.sizeName ?? ''} · ${row.sku}'),
          if (costs[row.variantId]?.inputAmount != null) ...[
            AppText.raw(ProductPricingKeys.marketCostCurrent.tr(context: context,namedArgs: {
              'amount': '${costs[row.variantId]!.inputAmount} (${state.currenciesById[costs[row.variantId]!.inputCurrencyId]?.code ?? ''})',
              'date': costs[row.variantId]!.createdAt ?? '',
            })),
            AppText.raw(ProductPricingKeys.marketCostBase.tr(context: context, namedArgs: {
              'amount': costs[row.variantId]!.baseCost ?? '',
            })),
          ] else
            const AppText(ProductPricingKeys.notAvailable),
          if (rules[row.variantId]?.ruleCostBasis != null)
            AppText.raw(ProductPricingKeys.marketCostBasis.tr(context: context, namedArgs: {
              'basis': rules[row.variantId]!.ruleCostBasis == 'average'
                  ? ProductPricingKeys.costBasisAverage.tr(context: context)
                  : ProductPricingKeys.costBasisLastPurchase.tr(context: context),
            })),
          AppButton(ProductPricingKeys.marketCostHistory, variant: AppButtonVariant.text,
            onPressed: () => cubit.loadVariantMarketCostHistory(row.variantId)),
          if (state.marketCostHistoryVariantId == row.variantId && state.marketCostHistory.isEmpty)
            const AppText(ProductPricingKeys.marketCostNoHistory),
          if (state.marketCostHistoryVariantId == row.variantId)
            for (final entry in state.marketCostHistory)
              AppText.raw('${entry.createdAt ?? ''} · ${entry.inputAmount ?? ''} ${state.currenciesById[entry.inputCurrencyId]?.code ?? ''} · ${ProductPricingKeys.marketCostBase.tr(context: context, namedArgs: {'amount': entry.baseCost ?? ''})} · FX ${entry.exchangeRate ?? ''} · ${entry.reason ?? ''}'),
        ],
      ],
    );
  }
}
