part of 'product_pricing_content.dart';

extension _ProductPricingContentSalesUnits on _ProductPricingContentState {
  Widget _content(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCatalog,
    bool canViewCosts,
    bool canManageCosts,
    SalesUnitsQuery? query,
  ) {
    if (!canManage && !canViewCatalog && !canViewCosts) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noPermission,
        variant: InlineBannerVariant.warning,
      );
    }
    final cubit = context.read<ProductPricingCubit>();
    final requestedPriceListId = query?.priceListId;
    if (requestedPriceListId != null) {
      final requestedLists = state.priceLists
          .where((list) => list.id == requestedPriceListId)
          .toList(growable: false);
      if (requestedLists.isNotEmpty &&
          state.selectedPriceList?.id != requestedLists.first.id) {
        final requestedList = requestedLists.first;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(cubit.selectPriceList(requestedList));
        });
      }
    }
    final colorNamesByKey = SalesUnitsVariantLabels.colors(widget.scope);
    final sizeNamesById = SalesUnitsVariantLabels.sizes(widget.scope);
    final visibleState = query == null
        ? state
        : state.copyWith(
            variants: SalesUnitsPriceFilters.applyRows(
              state.variants,
              query: query,
              canViewCosts: canViewCosts,
              colorNamesByKey: colorNamesByKey,
              sizeNamesById: sizeNamesById,
            ),
          );
    if (state.loading && state.priceLists.isEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (state.failure != null && state.priceLists.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(state.failure!.messageKey),
          AppButton(ProductPricingKeys.retry, onPressed: cubit.load),
        ],
      );
    }
    if (state.priceLists.isEmpty) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noLists,
        variant: InlineBannerVariant.warning,
      );
    }
    return _pricingBody(
      context,
      visibleState,
      canManage,
      canViewCatalog,
      canViewCosts,
      canManageCosts,
    );
  }

  Widget _pricingBody(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCatalog,
    bool canViewCosts,
    bool canManageCosts,
  ) {
    final modelPrice = ProductPricingFormatters.inferModelPrice(state.variants);
    final pendingNewVariants = widget.scope
            .latestPreviewSlice<VariantsPreviewSlice>()
            ?.values
            .where((row) => row['id'] == null)
            .length ??
        0;
    final noRate = state.exchangeRate == null ||
        state.variants.any((row) => row.priceSource.toUpperCase() == 'NO_RATE');
    final gap = SizedBox(height: context.ui.spacing.md);
    final rulesUnavailable =
        state.rulePricingUnavailable || state.applicableRulesUnavailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.failure != null) ...[
          InlineBanner(
            messageKey: state.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
          gap,
        ],
        ProductPricingSuccessBanner(state: state),
        AppText(
          SalesUnitsKeys.immediateSaveNotice,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.onSurfaceVariant,
        ),
        if (pendingNewVariants > 0)
          InlineBanner(
            messageKey: SalesUnitsKeys.pendingNewVariantsBanner,
            messageArgs: {'count': pendingNewVariants.toString()},
            variant: InlineBannerVariant.info,
          ),
        if (!canManage)
          const InlineBanner(
            messageKey: ProductPricingKeys.noPermission,
            variant: InlineBannerVariant.info,
          ),
        if (state.priceAlertsUnavailable)
          const InlineBanner(
            messageKey: ProductPricingKeys.alertsUnavailable,
            variant: InlineBannerVariant.warning,
          ),
        if (state.pricingDetailUnavailable)
          const InlineBanner(
            messageKey: ProductPricingKeys.pricingDetailUnavailable,
            variant: InlineBannerVariant.warning,
          ),
        if (noRate)
          const InlineBanner(
            messageKey: ProductPricingKeys.missingRateWarning,
            variant: InlineBannerVariant.warning,
          ),
        if (canManage || canViewCatalog || canManageCosts) ...[
          ProductPricingSalesUnitsSplitButton(
            scope: widget.scope,
            state: state,
            canManage: canManage,
            canViewCatalog: canViewCatalog,
            canManageCosts: canManageCosts,
          ),
          gap,
        ],
        ProductPricingSummary(state: state, canViewCosts: canViewCosts),
        gap,
        ProductPricingOverviewSection(
          state: state,
          canManage: canManage,
          canViewCosts: canViewCosts,
          showLocalFilters: widget.scope.salesUnitsViewController == null,
        ),
        gap,
        AppCollapsible(
          header: const AppText(
            ProductPricingKeys.listTools,
            type: AppTextType.titleMedium,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProductPricingHeader(
                state: state,
                onPriceListChanged: (list) {
                  unawaited(context.read<ProductPricingCubit>().selectPriceList(list));
                  widget.scope.salesUnitsViewController?.setPriceListFilter(
                    list.id,
                  );
                },
                onPrintPriceCards: PricingPriceCardsPrintAction.isSupported
                    ? () => PricingPriceCardsPrintAction.show(
                          context,
                          scope: widget.scope,
                          state: state,
                        )
                    : null,
                priceCardsUnsupported: !PricingPriceCardsPrintAction.isSupported,
              ),
              gap,
              if (state.showBaseCurrencyPrices)
                const InlineBanner(
                  messageKey: ProductPricingKeys.baseCurrencyReadOnly,
                  variant: InlineBannerVariant.info,
                ),
              ProductPricingMatrixSection(
                state: state,
                canManage: canManage && !state.showBaseCurrencyPrices,
              ),
              gap,
              ProductPricingVariantsSection(
                state: state,
                canManage: canManage && !state.showBaseCurrencyPrices,
                canViewCosts: false,
                canManageCosts: false,
                modelPrice: modelPrice,
                showMissingPriceButton:
                    widget.scope.salesUnitsViewController == null,
              ),
              gap,
              if (rulesUnavailable)
                const InlineBanner(
                  messageKey: ProductPricingKeys.ruleDataUnavailable,
                  variant: InlineBannerVariant.warning,
                ),
              ProductPricingRuleOutcomeBanner(state: state),
              ProductPricingRulesSection(
                state: state,
                productId: widget.scope.productId!,
                canManage: canManage,
              ),
            ],
          ),
        ),
        if (canViewCosts)
          AppCollapsible(
            header: const AppText(
              ProductPricingKeys.costsTab,
              type: AppTextType.titleMedium,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canManageCosts && state.baseCurrency == null)
                  const InlineBanner(
                    messageKey: ProductPricingKeys.noBaseCurrency,
                    variant: InlineBannerVariant.warning,
                  ),
                ProductMarketCostSection(state: state, canManage: canManageCosts),
                gap,
                ProductPricingVariantsSection(
                  state: state,
                  canManage: false,
                  canViewCosts: true,
                  canManageCosts: canManageCosts,
                  modelPrice: null,
                  showCostsOnly: true,
                  salesUnitsController: widget.scope.salesUnitsViewController,
                  scope: widget.scope,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
