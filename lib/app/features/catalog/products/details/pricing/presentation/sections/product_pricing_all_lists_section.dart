import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/helper/responsive_helper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingAllListsSection extends StatelessWidget {
  const ProductPricingAllListsSection({super.key, required this.state});

  final ProductPricingState state;

  @override
  Widget build(BuildContext context) {
    if (state.priceLists.length < 2) return const SizedBox.shrink();
    final sourceRows = state.variants.isNotEmpty
        ? state.variants
        : state.pricesByPriceList.isEmpty
            ? const []
            : state.pricesByPriceList.values.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          ProductPricingKeys.allPriceLists,
          type: AppTextType.titleMedium,
        ),
        SizedBox(height: context.ui.spacing.sm),
        if (state.priceListLoadFailures.isNotEmpty)
          const AppText(ProductPricingKeys.priceListLoadPartial),
        for (final variant in sourceRows)
          AppCard(
            padding: AppSpacing.sm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.raw(
                  '${variant.colorName ?? ''} · ${variant.sizeName ?? ''} · ${variant.sku}',
                  type: AppTextType.labelMedium,
                ),
                SizedBox(height: context.ui.spacing.sm),
                for (final list in state.priceLists) ...[
                  _priceForList(context, variant.variantId, list, state),
                  SizedBox(height: context.ui.spacing.xs),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _priceForList(
    BuildContext context,
    int variantId,
    ProductPricingPriceList list,
    ProductPricingState state,
  ) {
    if (state.priceListLoadFailures.contains(list.id)) {
      return AppText.raw(
        ProductPricingKeys.listPriceValue.tr(
          context: context,
          namedArgs: {
            'list': list.name,
            'amount': ProductPricingKeys.notAvailable.tr(context: context),
            'currency': list.currencyCode,
            'source': ProductPricingKeys.notAvailable.tr(context: context),
          },
        ),
      );
    }
    final rows = state.pricesByPriceList[list.id] ?? const [];
    final matches = rows.where((row) => row.variantId == variantId);
    if (matches.isEmpty) {
      return AppText.raw(
        ProductPricingKeys.noListPrice.tr(
          context: context,
          namedArgs: {'list': list.name},
        ),
      );
    }
    final row = matches.first;
    final amount = row.effectivePrice;
    if (row.priceSource.toUpperCase() == 'NO_RATE') {
      return AppText.raw(
        ProductPricingKeys.listPriceValue.tr(
          context: context,
          namedArgs: {
            'list': list.name,
            'amount': ProductPricingKeys.missingRate.tr(context: context),
            'currency': list.currencyCode,
            'source': ProductPricingFormatters.source(context, row.priceSource),
          },
        ),
      );
    }
    if (amount == null) {
      return AppText.raw(
        ProductPricingKeys.noListPrice.tr(
          context: context,
          namedArgs: {'list': list.name},
        ),
      );
    }
    final currency = state.currenciesById[list.currencyId];
    final formattedAmount = ProductPricingFormatters.formatPrice(
      context,
      amount,
      list,
      currency?.decimalPlaces,
      currency?.roundingMethod,
      currency?.roundingIncrement,
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AppText.raw(
        ProductPricingKeys.listPriceValue.tr(
          context: context,
          namedArgs: {
            'list': list.name,
            'amount': formattedAmount,
            'currency': list.currencyCode,
            'source': ProductPricingFormatters.source(context, row.priceSource),
          },
        ),
      ),
    );
  }
}
