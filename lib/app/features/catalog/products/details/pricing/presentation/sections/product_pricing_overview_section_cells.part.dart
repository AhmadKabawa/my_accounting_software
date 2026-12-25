part of 'product_pricing_overview_section.dart';

extension _OverviewCells on _OverviewState {
  List<DataTableColumn<ProductVariantPricing>> _columns(
    BuildContext context,
    List<ProductPricingPriceList> displayedLists,
  ) => [
    DataTableColumn(
      labelKey: ProductPricingKeys.variants,
      priority: DataTableColumnPriority.primary,
      flex: 2,
      cellBuilder: (context, row) => AppText.raw(
        '${row.colorName ?? ProductPricingKeys.notAvailable.tr(context: context)} · ${row.sizeName ?? ProductPricingKeys.notAvailable.tr(context: context)}\n${row.sku}',
      ),
    ),
    if (_view == 'data')
      DataTableColumn(
        labelKey: ProductPricingKeys.status,
        cellBuilder: (context, row) => AppText(
          row.isActive
              ? ProductPricingKeys.active
              : ProductPricingKeys.inactive,
        ),
      ),
    if (_view == 'barcode')
      DataTableColumn(
        labelKey: ProductPricingKeys.viewBarcode,
        cellBuilder: (context, row) {
          final codes = widget.barcodes?[row.variantId];
          if (widget.barcodes == null)
            return _ltr(ProductPricingKeys.notAvailable.tr(context: context));
          return codes == null
              ? const AppText(ProductPricingKeys.noBarcode)
              : _ltr(codes.join('\n'));
        },
      ),
    if (_view == 'quantity')
      DataTableColumn(
        labelKey: ProductPricingKeys.viewQuantity,
        numeric: true,
        cellBuilder: (context, row) => _ltr(
          row.quantityOnHand ??
              ProductPricingKeys.notAvailable.tr(context: context),
        ),
      ),
    for (final list
        in _view == 'price'
            ? displayedLists
            : const <ProductPricingPriceList>[])
      DataTableColumn(
        labelKey: ProductPricingKeys.price,
        labelText: '${list.name} (${list.currencyCode})',
        numeric: true,
        cellBuilder: (context, row) => _priceCell(context, list, row.variantId),
      ),
    if (_view == 'price' &&
        widget.salesUnitsQuery?.priceListIds.isNotEmpty == true) ...[
      DataTableColumn(
        labelKey: ProductPricingKeys.effectiveCurrency,
        cellBuilder: (context, row) {
          final currencyId =
              row.effectiveCurrencyId ?? displayedLists.firstOrNull?.currencyId;
          return _ltr(
            currencyId == null
                ? ProductPricingKeys.notAvailable.tr(context: context)
                : state.currenciesById[currencyId]?.code ??
                      currencyId.toString(),
          );
        },
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.validFrom,
        cellBuilder: (context, row) => _ltr(
          row.manualValidFrom == null || row.manualValidFrom!.isEmpty
              ? ProductPricingKeys.notAvailable.tr(context: context)
              : row.manualValidFrom!.split('T').first,
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.hasFuturePrice,
        cellBuilder: (context, row) => AppBadge(
          label: row.hasFuturePrice
              ? ProductPricingKeys.scheduled
              : ProductPricingKeys.noFuturePrice,
          tone: row.hasFuturePrice
              ? AppBadgeTone.warning
              : AppBadgeTone.neutral,
          size: AppBadgeSize.small,
        ),
      ),
    ],
    if (widget.canViewCosts &&
        _view == 'price' &&
        widget.salesUnitsQuery?.priceListIds.isNotEmpty == true) ...[
      DataTableColumn(
        labelKey: ProductPricingKeys.averageCost,
        numeric: true,
        cellBuilder: (context, row) => _ltr(
          ProductPricingFormatters.formatLookupMoney(
            context,
            row.averageCost,
            state.baseCurrency,
          ),
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.lastPurchaseCost,
        numeric: true,
        cellBuilder: (context, row) => _ltr(
          ProductPricingFormatters.formatLookupMoney(
            context,
            row.lastPurchaseCost,
            state.baseCurrency,
          ),
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.margin,
        numeric: true,
        cellBuilder: (context, row) {
          final margin = ProductPricingFormatters.calculateMarginPercent(
            sellingPrice: row.effectivePrice,
            costInBaseCurrency: row.averageCost ?? row.lastPurchaseCost,
            priceIsBaseCurrency:
                state.showBaseCurrencyPrices ||
                (state.selectedPriceList != null &&
                    state.baseCurrency != null &&
                    state.selectedPriceList!.currencyId ==
                        state.baseCurrency!.id),
            exchangeRate: state.exchangeRate,
            rateIsPriceToBase: state.exchangeRateIsPriceToBase,
          );
          return _ltr(
            margin == null
                ? ProductPricingKeys.marginUnavailable.tr(context: context)
                : ProductPricingFormatters.formatMargin(context, margin),
          );
        },
      ),
    ],
    if (_view == 'price')
      DataTableColumn(
        labelKey: ProductPricingKeys.status,
        cellBuilder: (context, row) => AppBadge(
          label: row.isActive
              ? ProductPricingKeys.active
              : ProductPricingKeys.inactive,
          tone: row.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
          size: AppBadgeSize.small,
        ),
      ),
  ];

  Widget _ltr(String text) => Directionality(
    textDirection: TextDirection.ltr,
    child: AppText.raw(text),
  );

  Widget _priceCell(
    BuildContext context,
    ProductPricingPriceList list,
    int variantId, {
    VoidCallback? onEdit,
  }) {
    final row = _priceIn(list.id, variantId);
    Widget amountCell(String amount) => onEdit == null
        ? Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(amount, style: salesUnitsNumberStyle(context)),
          )
        : AppButton.raw(
            amount,
            size: AppButtonSize.small,
            variant: AppButtonVariant.text,
            onPressed: onEdit,
          );
    if (row == null)
      return amountCell(ProductPricingKeys.notAvailable.tr(context: context));
    if (row.priceSource.toUpperCase() == 'NO_RATE' ||
        row.effectivePrice == null) {
      return amountCell(
        ProductPricingFormatters.source(context, row.priceSource),
      );
    }
    final currency = state.currenciesById[list.currencyId];
    final isFixedNonBase = row.fixedNonBase;
    final displayMoney = _displayMoney(row, list.currencyId);
    final displayCurrency = state.currenciesById[displayMoney?.currencyId];
    final displayPlaces = displayCurrency?.decimalPlaces;
    final canDisplay =
        AppMoneyDisplayPreferences.maybeOf(context)?.preferences != null &&
        displayMoney != null &&
        displayCurrency != null &&
        displayPlaces != null;
    final amount = isFixedNonBase
        ? ProductPricingFormatters.formatBaseCurrencyApproximation(
            context,
            row.effectivePrice,
            state.baseCurrency ?? currency,
            null,
            true,
            isAlreadyBaseCurrency: true,
          )
        : ProductPricingFormatters.formatPrice(
            context,
            row.effectivePrice,
            list,
            currency?.decimalPlaces,
            currency?.roundingMethod,
            currency?.roundingIncrement,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (canDisplay)
          InkWell(
            onTap: onEdit,
            child: AppBatchedMoneyText(
              money: displayMoney,
              currency: CurrencyDisplay(
                currencyId: displayMoney.currencyId,
                decimalPlaces: displayPlaces,
                label: displayCurrency.code,
                roundingMethod: ProductPricingFormatters.roundingMethod(
                  displayCurrency.roundingMethod,
                ),
              ),
            ),
          )
        else
          amountCell(amount),
        if (isFixedNonBase) ...[
          const AppBadge(
            label: ProductPricingKeys.fixedNonBaseWarning,
            tone: AppBadgeTone.warning,
            size: AppBadgeSize.small,
          ),
          AppText.raw(
            ProductPricingKeys.originalPriceValue.tr(
              context: context,
              namedArgs: {
                'amount':
                    row.originalAmount ??
                    ProductPricingKeys.notAvailable.tr(context: context),
                'currency': row.originalCurrencyId == null
                    ? ProductPricingKeys.notAvailable.tr(context: context)
                    : state.currenciesById[row.originalCurrencyId]?.code ??
                          row.originalCurrencyId.toString(),
              },
            ),
          ),
        ],
        AppText.raw(
          ProductPricingFormatters.source(context, row.priceSource),
          type: SalesUnitsTextStyles.secondary,
        ),
      ],
    );
  }
}
