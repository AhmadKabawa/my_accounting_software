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
    final visibleState = query == null
        ? state
        : state.copyWith(
            variants: SalesUnitsPriceFilters.applyRows(
              state.variants,
              query: query,
              canViewCosts: canViewCosts,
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
      canViewCosts,
      canManageCosts,
      allRows: state.variants,
    );
  }

  Widget _pricingBody(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCosts,
    bool canManageCosts, {
    required List<ProductVariantPricing> allRows,
  }) {
    final modelPrice = ProductPricingFormatters.inferModelPrice(state.variants);
    final noRate = state.exchangeRate == null ||
        state.variants.any((row) => row.priceSource.toUpperCase() == 'NO_RATE');
    final allVariantIds = allRows
        .map((row) => row.variantId)
        .toList(growable: false);
    final missingPriceIds = allRows
        .where(SalesUnitsPriceFilters.hasNoPrice)
        .map((row) => row.variantId)
        .toSet();
    final missingPriceCount = missingPriceIds.length;
    final minimumPriority = state.applicableRules.isEmpty
        ? 0
        : state.applicableRules
            .map((rule) => rule.priority)
            .reduce((a, b) => a < b ? a : b);
    final suggestedPriority = minimumPriority == -2147483648
        ? minimumPriority
        : minimumPriority - 1;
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
        if (canManage || canManageCosts)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppSplitButton.raw(
              SalesUnitsKeys.completePricesCount.tr(
                context: context,
                namedArgs: {'count': missingPriceCount.toString()},
              ),
              icon: AppIcons.add,
              onPressed: canManage
                  ? () => unawaited(
                      showProductPricingComposer(
                        context,
                        variantIds: missingPriceIds,
                      ),
                    )
                  : null,
              menuTooltipKey: SalesUnitsKeys.pricingToolsMenu,
              entries: [
                if (canManage)
                  AppMenuEntry(
                    label: ProductPricingKeys.newPricing,
                    icon: AppIcons.add,
                    onSelected: () =>
                        unawaited(showProductPricingComposer(context)),
                  ),
                if (canManage)
                  AppMenuEntry(
                    label: SalesUnitsKeys.pricingRulesTool,
                    icon: AppIcons.info,
                    onSelectedAsync: () async {
                      final productId = widget.scope.productId;
                      final priceListId = state.selectedPriceList?.id;
                      if (productId == null || priceListId == null) return;
                      await sl<ProductPriceRuleEditor>().show(
                        context: context,
                        productId: productId,
                        priceListId: priceListId,
                        suggestedPriority: suggestedPriority,
                      );
                    },
                    onSelected: () {},
                  ),
                if (canManageCosts)
                  AppMenuEntry(
                    label: ProductPricingKeys.addMarketCost,
                    icon: AppIcons.add,
                    enabled: state.currenciesById.isNotEmpty,
                    onSelected: () {},
                    onSelectedAsync: () async {
                      await ProductMarketCostDialog.add(
                        context,
                        allVariantIds,
                        state.currenciesById.values.toList(),
                      );
                    },
                  ),
                if (canManageCosts && state.baseCurrency != null)
                  AppMenuEntry(
                    label: SalesUnitsKeys.costCorrectionTool,
                    icon: AppIcons.edit,
                    onSelected: () {},
                    onSelectedAsync: () async {
                      await ProductPricingCostDialog.edit(
                        context,
                        allVariantIds,
                        null,
                        state.baseCurrency!,
                      );
                    },
                  ),
                AppMenuEntry(
                  label: ProductPricingKeys.showBaseCurrency,
                  icon: AppIcons.cash,
                  onSelected: context
                      .read<ProductPricingCubit>()
                      .toggleBaseCurrencyPrices,
                ),
              ],
            ),
          ),
        ProductPricingSuccessBanner(state: state),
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
        ProductPricingSummary(state: state, canViewCosts: canViewCosts),
        gap,
        ProductPricingOverviewSection(
          state: state,
          canManage: canManage,
          canViewCosts: canViewCosts,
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
                onToggleBaseCurrency: context.read<ProductPricingCubit>().toggleBaseCurrencyPrices,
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
                salesUnitsController: widget.scope.salesUnitsViewController,
                allRows: allRows,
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
                  allRows: allRows,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
