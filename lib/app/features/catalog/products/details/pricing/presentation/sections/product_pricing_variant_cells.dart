import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingVariantCells {
  const ProductPricingVariantCells(this.state);

  final ProductPricingState state;

  Widget identity(BuildContext context, ProductVariantPricing row) => AppText.raw(
    ProductPricingKeys.variantIdentity.tr(context: context, namedArgs: {
      'color': row.colorName ?? ProductPricingKeys.notAvailable.tr(context: context),
      'size': row.sizeName ?? ProductPricingKeys.notAvailable.tr(context: context),
      'sku': row.sku,
    }),
  );

  Widget effectivePrice(
    BuildContext context,
    ProductVariantPricing row,
    ProductPricingPriceList list,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppText.raw(
          row.priceSource.toUpperCase() == 'NO_RATE'
              ? ProductPricingKeys.missingRate.tr(context: context)
              : row.effectivePrice == null
                  ? ProductPricingKeys.missingPrice.tr(context: context)
                  : state.showBaseCurrencyPrices
                      ? ProductPricingFormatters.formatBaseCurrencyApproximation(
                          context,
                          row.effectivePrice,
                          state.baseCurrency,
                          state.exchangeRate,
                          state.exchangeRateIsPriceToBase,
                        )
                      : ProductPricingFormatters.formatPrice(
                          context, row.effectivePrice, list,
                          state.currencyDecimalPlaces,
                          state.currencyRoundingMethod,
                          state.currencyRoundingIncrement,
                        ),
        ),
      ),
      AppBadge(
        label: sourceKey(row.priceSource),
        tone: row.priceSource == 'MANUAL'
            ? AppBadgeTone.info
            : AppBadgeTone.neutral,
        size: AppBadgeSize.small,
      ),
    ],
  );

  Widget rulePrice(
    BuildContext context,
    ProductRulePricing? rule,
    ProductPricingPriceList list, {
    bool canViewCosts = false,
  }) {
    if (state.rulePricingUnavailable) {
      return const AppText(ProductPricingKeys.ruleDataUnavailable);
    }
    if (rule == null || rule.status == ProductRulePriceStatus.noRule) {
      return const AppText(ProductPricingKeys.rulePriceNoRule);
    }
    if (rule.status == ProductRulePriceStatus.noCost) {
      return const AppText(ProductPricingKeys.rulePriceNoCost);
    }
    if (rule.status == ProductRulePriceStatus.noRate) {
      return const AppText(ProductPricingKeys.rulePriceNoRate);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(ProductPricingFormatters.formatPrice(
            context, rule.rulePrice, list, state.currencyDecimalPlaces,
            state.currencyRoundingMethod, state.currencyRoundingIncrement,
          )),
        ),
        if (rule.ruleName != null)
          AppText.raw(rule.ruleName!, type: AppTextType.bodySmall),
        if (rule.rulePercentage != null) ...[
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(ProductPricingFormatters.formatRuleEquation(
              context, rule.ruleMethod, rule.rulePercentage,
            ) ?? ''),
          ),
          if (canViewCosts) ...[
            AppText.raw(ProductPricingKeys.ruleCostBasisValue.tr(
              context: context,
              namedArgs: {'basis': costBasisLabel(context, rule.ruleCostBasis)},
            )),
            AppText.raw(ProductPricingKeys.baseCostValue.tr(
              context: context,
              namedArgs: {
                'amount': '\u2066${ProductPricingFormatters.formatLookupMoney(
                  context, rule.baseCost, state.baseCurrency,
                )}\u2069',
              },
            )),
          ],
        ],
      ],
    );
  }

  Widget difference(
    BuildContext context,
    ProductVariantPricing row,
    ProductRulePricing? rule,
    ProductPricingPriceList list,
  ) {
    if (row.manualPrice == null || rule?.rulePrice == null) {
      return const AppText(ProductPricingKeys.notAvailable);
    }
    final comparison = ProductPricingFormatters.compareManualToRule(
      row.manualPrice, rule!.rulePrice,
    );
    final badge = switch (comparison) {
      RulePriceComparison.manualHigher => ProductPricingKeys.manualAbove,
      RulePriceComparison.manualLower => ProductPricingKeys.manualBelow,
      RulePriceComparison.matches => ProductPricingKeys.manualMatches,
      RulePriceComparison.unavailable => ProductPricingKeys.notAvailable,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppBadge(
          label: ProductPricingKeys.manualOverridesRule,
          tone: AppBadgeTone.info,
          size: AppBadgeSize.small,
        ),
        AppBadge(
          label: badge,
          tone: comparison == RulePriceComparison.matches
              ? AppBadgeTone.success
              : AppBadgeTone.warning,
          size: AppBadgeSize.small,
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(ProductPricingFormatters.formatRuleDifference(
            context, row.manualPrice, rule.rulePrice, list,
            state.currencyDecimalPlaces, state.currencyRoundingMethod,
            state.currencyRoundingIncrement,
          )),
        ),
      ],
    );
  }

  Widget compactCard(
    BuildContext context,
    ProductVariantPricing row,
    ProductRulePricing? rule,
    ProductPricingPriceList list, {
    required bool canViewCosts,
    bool showCostsOnly = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      identity(context, row),
      if (!showCostsOnly) ...[
        labelledValue(context, ProductPricingKeys.price, effectivePrice(context, row, list)),
        labelledValue(context, ProductPricingKeys.rulePrice, rulePrice(
          context, rule, list, canViewCosts: canViewCosts,
        )),
        labelledValue(context, ProductPricingKeys.ruleDifference, difference(context, row, rule, list)),
      ],
      if (canViewCosts) costSummary(context, row),
    ],
  );

  Widget labelledValue(
    BuildContext context,
    ProductPricingKeys label,
    Widget value,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, type: AppTextType.labelSmall),
      value,
    ],
  );

  Widget costSummary(BuildContext context, ProductVariantPricing row) => Wrap(
    spacing: AppSpacing.sm.of(context),
    runSpacing: AppSpacing.xs.of(context),
    children: [
      labelledCost(
        context,
        ProductPricingKeys.averageCost,
        ProductPricingFormatters.formatLookupMoney(
          context, row.averageCost, state.baseCurrency,
        ),
      ),
      labelledCost(
        context,
        ProductPricingKeys.lastPurchaseCost,
        ProductPricingFormatters.formatLookupMoney(
          context, row.lastPurchaseCost, state.baseCurrency,
        ),
      ),
      labelledCost(
        context,
        ProductPricingKeys.margin,
        ProductPricingFormatters.formatMargin(context, row.profitMargin),
      ),
    ],
  );

  Widget labelledCost(
    BuildContext context,
    ProductPricingKeys label,
    String value,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText.raw(label.tr(context: context)),
      SizedBox(width: AppSpacing.xs.of(context)),
      ltr(value),
    ],
  );
  Widget ltr(String value) => Directionality(
    textDirection: TextDirection.ltr,
    child: AppText.raw(value),
  );

  ProductPricingKeys sourceKey(String value) => switch (value.toUpperCase()) {
    'MANUAL' => ProductPricingKeys.manual,
    'RULE' || 'AUTOMATIC' => ProductPricingKeys.rule,
    'NO_RATE' => ProductPricingKeys.missingRate,
    _ => ProductPricingKeys.missingPrice,
  };

  String costBasisLabel(BuildContext context, String? basis) =>
      basis == 'average'
          ? ProductPricingKeys.costBasisAverage.tr(context: context)
          : ProductPricingKeys.costBasisLastPurchase.tr(context: context);
}
