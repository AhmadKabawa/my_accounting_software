part of 'product_pricing_content.dart';

extension _ProductPricingContentSalesUnitsBody on _ProductPricingContentState {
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
        if (canManage || canManageCosts) ...[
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
                if (widget.scope.canManage && !widget.scope.readOnly)
                  AppMenuEntry(
                    label: SalesUnitsKeys.menuNewVariant,
                    icon: AppIcons.add,
                    onSelected: () => widget.scope.navigateTo(
                      const ProductDetailsLocation(
                        tab: ProductDetailsTab.variants,
                      ),
                    ),
                  ),
                if (canManage)
                  AppMenuEntry(
                    label: SalesUnitsKeys.menuPrice,
                    icon: AppIcons.sale,
                    onSelected: () =>
                        unawaited(showProductPricingComposer(context)),
                  ),
                if (widget.scope.canManage && !widget.scope.readOnly)
                  AppMenuEntry(
                    label: SalesUnitsKeys.menuFactoryBarcode,
                    icon: AppIcons.scan,
                    onSelected: () => widget.scope.navigateTo(
                      const ProductDetailsLocation(
                        tab: ProductDetailsTab.details,
                        section: ProductDetailsSection.barcodes,
                      ),
                    ),
                  ),
                if (widget.scope.canManage && !widget.scope.readOnly)
                  AppMenuEntry(
                    label: SalesUnitsKeys.menuGenerateInternal,
                    icon: AppIcons.check,
                    onSelected: () {},
                    onSelectedAsync: () async {
                      await requestSalesUnitsInternalBarcodes(
                        context,
                        widget.scope,
                      );
                    },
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
                    label: SalesUnitsKeys.menuMarketCost,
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
          SizedBox(height: context.ui.spacing.sm),
        ],
        ProductPricingSalesAlerts(
          state: state,
          canManage: canManage,
          noRate: noRate,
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
              if (state.showBaseCurrencyPrices) ...[
                const InlineBanner(
                  messageKey: ProductPricingKeys.baseCurrencyReadOnly,
                  variant: InlineBannerVariant.info,
                ),
                gap,
              ],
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
              if (rulesUnavailable) ...[
                const InlineBanner(
                  messageKey: ProductPricingKeys.ruleDataUnavailable,
                  variant: InlineBannerVariant.warning,
                ),
                gap,
              ],
              ProductPricingRuleOutcomeBanner(state: state),
              gap,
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
                if (canManageCosts && state.baseCurrency == null) ...[
                  const InlineBanner(
                    messageKey: ProductPricingKeys.noBaseCurrency,
                    variant: InlineBannerVariant.warning,
                  ),
                  gap,
                ],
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
