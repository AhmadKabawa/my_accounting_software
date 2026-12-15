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

class ProductPricingListPriceCell extends StatelessWidget {
  const ProductPricingListPriceCell({
    super.key,
    required this.state,
    required this.row,
    required this.list,
  });

  final ProductPricingState state;
  final ProductVariantPricing row;
  final ProductPricingPriceList list;

  ProductPricingKeys _sourceKey(String source) => switch (source.toUpperCase()) {
    'MANUAL' => ProductPricingKeys.manual,
    'RULE' || 'AUTOMATIC' => ProductPricingKeys.rule,
    'NO_RATE' => ProductPricingKeys.missingRate,
    _ => ProductPricingKeys.missingPrice,
  };

  @override
  Widget build(BuildContext context) {
    final currency = state.currenciesById[list.currencyId];
    final value = row.priceSource.toUpperCase() == 'NO_RATE'
        ? ProductPricingKeys.missingRate.tr(context: context)
        : row.effectivePrice == null
            ? ProductPricingKeys.missingPrice.tr(context: context)
            : ProductPricingFormatters.formatPrice(
                context,
                row.effectivePrice,
                list,
                currency?.decimalPlaces,
                currency?.roundingMethod,
                currency?.roundingIncrement,
              );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(value),
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppBadge(
          label: _sourceKey(row.priceSource),
          tone: row.priceSource.toUpperCase() == 'MANUAL'
              ? AppBadgeTone.info
              : AppBadgeTone.neutral,
          size: AppBadgeSize.small,
        ),
      ],
    );
  }
}
