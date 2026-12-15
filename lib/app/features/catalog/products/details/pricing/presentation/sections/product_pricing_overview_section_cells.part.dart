part of 'product_pricing_overview_section.dart';

extension _OverviewCells on _OverviewState {
  Widget _ltr(String text) => Directionality(
    textDirection: TextDirection.ltr,
    child: AppText.raw(text),
  );

  Widget _priceCell(BuildContext context, ProductPricingPriceList list, int variantId) {
    final row = _priceIn(list.id, variantId);
    if (row == null) return _ltr(ProductPricingKeys.notAvailable.tr(context: context));
    if (row.priceSource.toUpperCase() == 'NO_RATE' || row.effectivePrice == null) {
      return AppText.raw(ProductPricingFormatters.source(context, row.priceSource));
    }
    final currency = state.currenciesById[list.currencyId];
    final isFixedNonBase = row.fixedNonBase;
    final amount = isFixedNonBase
        ? ProductPricingFormatters.formatBaseCurrencyApproximation(
            context, row.effectivePrice,
            state.baseCurrency ?? currency, null, true,
            isAlreadyBaseCurrency: true,
          )
        : ProductPricingFormatters.formatPrice(
            context, row.effectivePrice, list, currency?.decimalPlaces,
            currency?.roundingMethod, currency?.roundingIncrement,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _ltr(amount),
        if (isFixedNonBase) ...[
          const AppBadge(label: ProductPricingKeys.fixedNonBaseWarning, tone: AppBadgeTone.warning, size: AppBadgeSize.small),
          AppText.raw(ProductPricingKeys.originalPriceValue.tr(
            context: context,
            namedArgs: {
              'amount': row.originalAmount ?? ProductPricingKeys.notAvailable.tr(context: context),
              'currency': row.originalCurrencyId == null
                  ? ProductPricingKeys.notAvailable.tr(context: context)
                  : state.currenciesById[row.originalCurrencyId]?.code ?? row.originalCurrencyId.toString(),
            },
          )),
        ],
        AppText.raw(
          ProductPricingFormatters.source(context, row.priceSource),
          type: AppTextType.labelSmall,
        ),
      ],
    );
  }
}
