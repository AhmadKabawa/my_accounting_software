part of 'product_pricing_overview_section.dart';

extension _OverviewTableParts on _OverviewState {
  bool _draftMatchesSharedQuery(
    Map<String, Object?> row,
    SalesUnitsQuery? query,
  ) {
    if (query == null) return true;
    if (query.variantRecord == SalesUnitsVariantRecordFilter.saved) return false;
    final color = row['product_color_name']?.toString() ?? '';
    final size = row['size_name']?.toString() ?? '';
    final sku = row['sku']?.toString() ?? '';
    final variantName = row['variant_name']?.toString() ?? '';
    final search = query.search.trim().toLowerCase();
    if (search.isNotEmpty &&
        ![color, size, sku, variantName]
            .any((value) => value.toLowerCase().contains(search))) {
      return false;
    }
    final colorId = row['product_color_id']?.toString();
    final colorTempId = row['product_color_temp_id']?.toString();
    if (query.colorKey != null &&
        query.colorKey != 'id:$colorId' &&
        query.colorKey != 'draft:$colorTempId' &&
        query.colorKey != colorId &&
        query.colorKey != colorTempId) {
      return false;
    }
    final sizeId = row['size_id'];
    if (query.sizeId != null && sizeId?.toString() != query.sizeId.toString()) {
      return false;
    }
    if (query.brokenReferenceOnly && color.isNotEmpty && size.isNotEmpty) return false;
    final active = row['is_active'] != false;
    if (query.status == SalesUnitsStatusFilter.active && !active) return false;
    if (query.status == SalesUnitsStatusFilter.inactive && active) return false;
    if (query.priceSource != SalesUnitsPriceSourceFilter.all) return false;
    if (query.priceIssue != SalesUnitsPriceIssueFilter.all &&
        query.priceIssue != SalesUnitsPriceIssueFilter.missingPrice) {
      return false;
    }
    return true;
  }

  SalesUnitsColumnSet<SalesUnitsTableRow<Object>> _sharedColumnSet(
    BuildContext context,
    List<ProductPricingPriceList> displayedLists,
  ) {
    SalesUnitsColumn<SalesUnitsTableRow<Object>> textColumn({
      required String id,
      required AppKey titleKey,
      String? titleText,
      required Widget Function(BuildContext, SalesUnitsTableRow<Object>) builder,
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
      controlStateForRow: stateForRow ??
          (_) => const SalesUnitsControlState.enabled(),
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
              row.isActive ? ProductPricingKeys.active : ProductPricingKeys.inactive,
            ),
          ),
        if (_view == 'barcode')
          textColumn(
            id: 'barcode',
            titleKey: ProductPricingKeys.viewBarcode,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) return const AppText(ProductPricingKeys.noBarcode);
              final codes = widget.barcodes?[data.variantId];
              return _ltr(codes?.join('\\n') ?? ProductPricingKeys.notAvailable.tr(context: context));
            },
          ),
        if (_view == 'quantity')
          textColumn(
            id: 'quantity',
            titleKey: ProductPricingKeys.viewQuantity,
            builder: (context, row) => _ltr(
              row.quantity ?? ProductPricingKeys.notAvailable.tr(context: context),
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
                    ? _priceCell(context, list, data.variantId)
                    : _ltr(ProductPricingKeys.notAvailable.tr(context: context));
              },
              stateForRow: (row) {
                if (row.isDraft) {
                  return const SalesUnitsControlState.disabled(
                    SalesUnitsKeys.bulkSkipDraftRequiresSave,
                  );
                }
                if (!widget.canManage) {
                  return const SalesUnitsControlState.disabled(ProductPricingKeys.noPermission);
                }
                if (state.showBaseCurrencyPrices) {
                  return const SalesUnitsControlState.disabled(ProductPricingKeys.baseCurrencyReadOnly);
                }
                return const SalesUnitsControlState.enabled();
              },
              editBuilder: (context, row) {
                final data = row.data;
                if (data is! ProductVariantPricing) {
                  return const AppText(ProductPricingKeys.unsavedProduct);
                }
                final listRows = state.pricesByPriceList[list.id] ?? const <ProductVariantPricing>[];
                final currency = state.currenciesById[list.currencyId];
                return AppButton(
                  ProductPricingKeys.enterPrice,
                  variant: AppButtonVariant.text,
                  onPressed: state.saving
                      ? null
                      : () => ProductPricingDialogs.editPrice(
                            context,
                            [data.variantId],
                            listRows,
                            list,
                            currency?.decimalPlaces,
                            currency?.roundingMethod,
                            currency?.roundingIncrement,
                            state.exchangeRate,
                            state.exchangeRateIsPriceToBase,
                          ),
                );
              },
            ),
        if (_view == 'price' && widget.salesUnitsQuery?.priceListIds.isNotEmpty == true) ...[
          textColumn(
            id: 'effectiveCurrency',
            titleKey: ProductPricingKeys.effectiveCurrency,
            priority: DataTableColumnPriority.primary,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) {
                return _ltr(ProductPricingKeys.notAvailable.tr(context: context));
              }
              final currencyId = data.effectiveCurrencyId ?? displayedLists.firstOrNull?.currencyId;
              return currencyId == null
                  ? _ltr(ProductPricingKeys.notAvailable.tr(context: context))
                  : _ltr(state.currenciesById[currencyId]?.code ?? currencyId.toString());
            },
          ),
          textColumn(
            id: 'validFrom',
            titleKey: ProductPricingKeys.validFrom,
            priority: DataTableColumnPriority.primary,
            builder: (context, row) {
              final data = row.data;
              final value = data is ProductVariantPricing ? data.manualValidFrom : null;
              return _ltr(value == null || value.isEmpty
                  ? ProductPricingKeys.notAvailable.tr(context: context)
                  : value.split('T').first);
            },
          ),
          textColumn(
            id: 'validTo',
            titleKey: ProductPricingKeys.validTo,
            priority: DataTableColumnPriority.primary,
            width: SalesUnitsColumnWidths.compact,
            builder: (context, row) {
              final data = row.data;
              final value = data is ProductVariantPricing ? data.manualValidTo : null;
              return _ltr(value == null || value.isEmpty
                  ? ProductPricingKeys.notAvailable.tr(context: context)
                  : value.split('T').first);
            },
          ),
          textColumn(
            id: 'hasFuturePrice',
            titleKey: ProductPricingKeys.hasFuturePrice,
            priority: DataTableColumnPriority.primary,
            builder: (context, row) {
              final data = row.data;
              final hasFuture = data is ProductVariantPricing && data.hasFuturePrice;
              return AppBadge(
                label: hasFuture ? ProductPricingKeys.scheduled : ProductPricingKeys.noFuturePrice,
                tone: hasFuture ? AppBadgeTone.warning : AppBadgeTone.neutral,
                size: AppBadgeSize.small,
              );
            },
          ),
        ],
        if (widget.canViewCosts && _view == 'price' &&
            widget.salesUnitsQuery?.priceListIds.isNotEmpty == true) ...[
          textColumn(
            id: 'averageCost',
            titleKey: ProductPricingKeys.averageCost,
            priority: DataTableColumnPriority.primary,
            builder: (context, row) => _ltr(
              row.averageCost ?? ProductPricingKeys.notAvailable.tr(context: context),
            ),
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
          ),
          textColumn(
            id: 'lastPurchaseCost',
            titleKey: ProductPricingKeys.lastPurchaseCost,
            priority: DataTableColumnPriority.primary,
            builder: (context, row) => _ltr(
              row.lastPurchaseCost ?? ProductPricingKeys.notAvailable.tr(context: context),
            ),
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
          ),
          textColumn(
            id: 'margin',
            titleKey: ProductPricingKeys.margin,
            priority: DataTableColumnPriority.primary,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) {
                return _ltr(ProductPricingKeys.marginUnavailable.tr(context: context));
              }
              final margin = ProductPricingFormatters.calculateMarginPercent(
                sellingPrice: data.effectivePrice,
                costInBaseCurrency: data.averageCost ?? data.lastPurchaseCost,
                priceIsBaseCurrency: state.showBaseCurrencyPrices ||
                    (state.selectedPriceList != null && state.baseCurrency != null &&
                        state.selectedPriceList!.currencyId == state.baseCurrency!.id),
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
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
          ),
        ],
        if (_view == 'price')
          textColumn(
            id: 'status',
            titleKey: ProductPricingKeys.status,
            builder: (context, row) => AppBadge(
              label: row.isActive ? ProductPricingKeys.active : ProductPricingKeys.inactive,
              tone: row.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
              size: AppBadgeSize.small,
            ),
          ),
      ],
    );
  }


}
