import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stat_card/app_stat_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingSummary extends StatelessWidget {
  const ProductPricingSummary({super.key, required this.state, required this.canViewCosts});
  final ProductPricingState state;
  final bool canViewCosts;

  @override
  Widget build(BuildContext context) {
    final variants = state.variants;
    final missingPrice = variants.where((row) =>
      row.effectivePrice == null || row.priceSource.toUpperCase() == 'NONE').length;
    final missingCost = variants.where((row) =>
      row.averageCost == null && row.lastPurchaseCost == null).length;
    final belowCost = variants.where((row) =>
      row.profitMargin != null &&
      (num.tryParse(row.profitMargin!) ?? 0) < 0).length;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SizedBox(width: 170, child: AppStatCard(
          titleKey: ProductPricingKeys.missingPriceTitle,
          value: '$missingPrice',
        )),
        if (canViewCosts)
          SizedBox(width: 170, child: AppStatCard(
            titleKey: ProductPricingKeys.missingCostTitle,
            value: '$missingCost',
          )),
        if (canViewCosts)
          SizedBox(width: 170, child: AppStatCard(
            titleKey: ProductPricingKeys.belowCostTitle,
            value: '$belowCost',
          )),
      ],
    );
  }
}