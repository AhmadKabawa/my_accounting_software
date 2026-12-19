import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingRuleCell {
  const ProductPricingRuleCell(this.state);

  final ProductPricingState state;

  Widget build(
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
    if (rule.status == ProductRulePriceStatus.unknown) {
      return const AppText(ProductPricingKeys.rulePriceUnknown);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(
            ProductPricingFormatters.formatPrice(
              context,
              rule.rulePrice,
              list,
              state.currencyDecimalPlaces,
              state.currencyRoundingMethod,
              state.currencyRoundingIncrement,
            ),
          ),
        ),
        if (rule.ruleName != null)
          AppText.raw(rule.ruleName!, type: AppTextType.bodySmall),
        if (rule.rulePercentage != null) ...[
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(
              ProductPricingFormatters.formatRuleEquation(
                    context,
                    rule.ruleMethod,
                    rule.rulePercentage,
                  ) ??
                  '',
            ),
          ),
          if (canViewCosts) ...[
            AppText.raw(
              ProductPricingKeys.ruleCostBasisValue.tr(
                context: context,
                namedArgs: {
                  'basis': _costBasisLabel(context, rule.ruleCostBasis),
                },
              ),
            ),
            AppText.raw(
              ProductPricingKeys.baseCostValue.tr(
                context: context,
                namedArgs: {
                  'amount':
                      '\u2066${ProductPricingFormatters.formatLookupMoney(context, rule.baseCost, state.baseCurrency)}\u2069',
                },
              ),
            ),
          ],
        ],
      ],
    );
  }

  String _costBasisLabel(BuildContext context, String? basis) =>
      basis == 'average'
      ? ProductPricingKeys.costBasisAverage.tr(context: context)
      : ProductPricingKeys.costBasisLastPurchase.tr(context: context);
}
