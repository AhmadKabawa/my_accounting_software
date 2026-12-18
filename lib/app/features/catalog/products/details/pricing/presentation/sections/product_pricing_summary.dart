import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingSummary extends StatelessWidget {
  const ProductPricingSummary({
    super.key,
    required this.state,
    required this.canViewCosts,
  });

  final ProductPricingState state;
  final bool canViewCosts;

  @override
  Widget build(BuildContext context) {
    final variants = state.variants;
    final missingPrice = variants
        .where(
          (row) =>
              row.effectivePrice == null ||
              row.priceSource.toUpperCase() == 'NONE',
        )
        .length;
    final missingCost = variants
        .where((row) => row.averageCost == null && row.lastPurchaseCost == null)
        .length;
    final belowCost = variants
        .where(
          (row) =>
              row.profitMargin != null &&
              (num.tryParse(row.profitMargin!) ?? 0) < 0,
        )
        .length;
    return ListStatsBar<String>(
      selected: null,
      onSelected: null,
      items: [
        StatItem(
          labelKey: ProductPricingKeys.missingPriceTitle,
          value: '\u2066$missingPrice\u2069',
          filter: 'missing_price',
          icon: AppIcons.products,
          tone: AppBadgeTone.neutral,
        ),
        if (canViewCosts)
          StatItem(
            labelKey: ProductPricingKeys.missingCostTitle,
            value: '\u2066$missingCost\u2069',
            filter: 'missing_cost',
            icon: AppIcons.products,
            tone: AppBadgeTone.warning,
          ),
        if (canViewCosts)
          StatItem(
            labelKey: ProductPricingKeys.belowCostTitle,
            value: '\u2066$belowCost\u2069',
            filter: 'below_cost',
            icon: AppIcons.products,
            tone: AppBadgeTone.warning,
          ),
      ],
    );
  }
}
