part of 'product_pricing_overview_section.dart';

extension _OverviewTableParts on _OverviewState {
  SalesUnitsColumnSet<SalesUnitsTableRow<Object>> _sharedColumnSet(
    BuildContext context,
    List<ProductPricingPriceList> displayedLists,
  ) {
    SalesUnitsColumn<SalesUnitsTableRow<Object>> textColumn({
      required String id,
      required AppKey titleKey,
      String? titleText,
      required Widget Function(BuildContext, SalesUnitsTableRow<Object>)
      builder,
      double width = SalesUnitsColumnWidths.standard,
      DataTableColumnPriority priority = DataTableColumnPriority.secondary,
      SalesUnitsControlState Function(SalesUnitsTableRow<Object>)? stateForRow,
      Widget Function(BuildContext, SalesUnitsTableRow<Object>)? editBuilder,
    }) => SalesUnitsColumn(
      id: id,
      titleKey: titleKey,
      titleText: titleText,
      width: width,
      priority: priority,
      controlStateForRow:
          stateForRow ?? (_) => const SalesUnitsControlState.enabled(),
      displayCellBuilder: builder,
      editCellBuilder: editBuilder,
    );

    return SalesUnitsColumnSet<SalesUnitsTableRow<Object>>(
      identityColumn: salesUnitsIdentityColumn<Object>(),
      columns: [
        if (_view == 'data')
          textColumn(
            id: 'status',
            titleKey: ProductPricingKeys.status,
            builder: (context, row) => AppText(
              row.isActive
                  ? ProductPricingKeys.active
                  : ProductPricingKeys.inactive,
            ),
          ),
        if (_view == 'barcode')
          textColumn(
            id: 'barcode',
            titleKey: ProductPricingKeys.viewBarcode,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing)
                return const AppText(ProductPricingKeys.noBarcode);
              final codes = widget.barcodes?[data.variantId];
              return _ltr(
                codes?.join('\\n') ??
                    ProductPricingKeys.notAvailable.tr(context: context),
              );
            },
          ),
        if (_view == 'quantity')
          textColumn(
            id: 'quantity',
            titleKey: ProductPricingKeys.viewQuantity,
            builder: (context, row) => _ltr(
              row.quantity ??
                  ProductPricingKeys.notAvailable.tr(context: context),
            ),
            width: SalesUnitsColumnWidths.compact,
          ),
        if (_view == 'price')
          for (final list in displayedLists)
            textColumn(
              id: 'price-${list.id}',
              titleKey: ProductPricingKeys.price,
              titleText: '${list.name} (${list.currencyCode})',
              builder: (context, row) {
                final data = row.data;
                return data is ProductVariantPricing
                    ? _priceCell(
                        context,
                        list,
                        data.variantId,
                        onEdit:
                            widget.onPricePressed != null &&
                                widget.canManage &&
                                !state.saving &&
                                !state.showBaseCurrencyPrices
                            ? () => widget.onPricePressed!(data, list)
                            : null,
                      )
                    : _ltr(
                        ProductPricingKeys.notAvailable.tr(context: context),
                      );
              },
              stateForRow: (row) {
                if (row.isDraft) {
                  return const SalesUnitsControlState.disabled(
                    SalesUnitsKeys.bulkSkipDraftRequiresSave,
                  );
                }
                if (!widget.canManage) {
                  return const SalesUnitsControlState.disabled(
                    ProductPricingKeys.noPermission,
                  );
                }
                if (state.showBaseCurrencyPrices) {
                  return const SalesUnitsControlState.disabled(
                    ProductPricingKeys.baseCurrencyReadOnly,
                  );
                }
                return const SalesUnitsControlState.enabled();
              },
            ),
        if (_view == 'price' &&
            widget.salesUnitsQuery?.priceListIds.isNotEmpty == true) ...[
          textColumn(
            id: 'effectiveCurrency',
            titleKey: ProductPricingKeys.effectiveCurrency,
            priority: DataTableColumnPriority.hiddenOnMobile,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) {
                return _ltr(
                  ProductPricingKeys.notAvailable.tr(context: context),
                );
              }
              final currencyId =
                  data.effectiveCurrencyId ??
                  displayedLists.firstOrNull?.currencyId;
              return currencyId == null
                  ? _ltr(ProductPricingKeys.notAvailable.tr(context: context))
                  : _ltr(
                      state.currenciesById[currencyId]?.code ??
                          currencyId.toString(),
                    );
            },
          ),
          textColumn(
            id: 'validFrom',
            titleKey: ProductPricingKeys.validFrom,
            priority: DataTableColumnPriority.hiddenOnMobile,
            builder: (context, row) {
              final data = row.data;
              final value = data is ProductVariantPricing
                  ? data.manualValidFrom
                  : null;
              return _ltr(
                value == null || value.isEmpty
                    ? ProductPricingKeys.notAvailable.tr(context: context)
                    : value.split('T').first,
              );
            },
          ),
          textColumn(
            id: 'validTo',
            titleKey: ProductPricingKeys.validTo,
            priority: DataTableColumnPriority.hiddenOnMobile,
            width: SalesUnitsColumnWidths.compact,
            builder: (context, row) {
              final data = row.data;
              final value = data is ProductVariantPricing
                  ? data.manualValidTo
                  : null;
              return _ltr(
                value == null || value.isEmpty
                    ? ProductPricingKeys.notAvailable.tr(context: context)
                    : value.split('T').first,
              );
            },
          ),
          textColumn(
            id: 'hasFuturePrice',
            titleKey: ProductPricingKeys.hasFuturePrice,
            priority: DataTableColumnPriority.hiddenOnMobile,
            builder: (context, row) {
              final data = row.data;
              final hasFuture =
                  data is ProductVariantPricing && data.hasFuturePrice;
              return AppBadge(
                label: hasFuture
                    ? ProductPricingKeys.scheduled
                    : ProductPricingKeys.noFuturePrice,
                tone: hasFuture ? AppBadgeTone.warning : AppBadgeTone.neutral,
                size: AppBadgeSize.small,
              );
            },
          ),
        ],
        if (widget.canViewCosts &&
            _view == 'price' &&
            widget.salesUnitsQuery?.priceListIds.isNotEmpty == true) ...[
          textColumn(
            id: 'averageCost',
            titleKey: ProductPricingKeys.averageCost,
            builder: (context, row) => _ltr(
              row.averageCost ??
                  ProductPricingKeys.notAvailable.tr(context: context),
            ),
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(
                    SalesUnitsKeys.bulkSkipDraftRequiresSave,
                  )
                : const SalesUnitsControlState.enabled(),
          ),
          textColumn(
            id: 'lastPurchaseCost',
            titleKey: ProductPricingKeys.lastPurchaseCost,
            builder: (context, row) => _ltr(
              row.lastPurchaseCost ??
                  ProductPricingKeys.notAvailable.tr(context: context),
            ),
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(
                    SalesUnitsKeys.bulkSkipDraftRequiresSave,
                  )
                : const SalesUnitsControlState.enabled(),
          ),
          textColumn(
            id: 'margin',
            titleKey: ProductPricingKeys.margin,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) {
                return _ltr(
                  ProductPricingKeys.marginUnavailable.tr(context: context),
                );
              }
              final margin = ProductPricingFormatters.calculateMarginPercent(
                sellingPrice: data.effectivePrice,
                costInBaseCurrency: data.averageCost ?? data.lastPurchaseCost,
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
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(
                    SalesUnitsKeys.bulkSkipDraftRequiresSave,
                  )
                : const SalesUnitsControlState.enabled(),
          ),
        ],
        if (_view == 'price')
          textColumn(
            id: 'status',
            titleKey: ProductPricingKeys.status,
            builder: (context, row) => AppBadge(
              label: row.isActive
                  ? ProductPricingKeys.active
                  : ProductPricingKeys.inactive,
              tone: row.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
              size: AppBadgeSize.small,
            ),
          ),
      ],
    );
  }
}
