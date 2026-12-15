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
    final cubit = context.read<ProductPricingCubit>();
    final controller = widget.scope.salesUnitsViewController;
    final selectionMode = controller?.state.selectionMode ?? false;
    final selectedIds = controller?.state.selectedRowKeys
        .where((key) => key.startsWith('id:'))
        .map((key) => int.tryParse(key.substring(3)))
        .whereType<int>()
        .toSet();
    final canEditPrices = canManage && !state.showBaseCurrencyPrices;
    final priceList = state.selectedPriceList;
    final rowActions = priceList == null
        ? null
        : ProductPricingVariantsSection(
            state: state,
            canManage: canEditPrices,
            canViewCosts: false,
            canManageCosts: false,
            modelPrice: modelPrice,
          );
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
        if (canManage || canViewCatalog || canManageCosts) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ProductPricingSalesUnitsSplitButton(
              scope: widget.scope,
              state: state,
              canManage: canManage,
              canViewCatalog: canViewCatalog,
              canManageCosts: canManageCosts,
              onPrintPriceCards: PricingPriceCardsPrintAction.isSupported
                  ? () => PricingPriceCardsPrintAction.show(
                      context,
                      scope: widget.scope,
                      state: state,
                    )
                  : null,
            ),
          ),
          gap,
        ],
        ProductPricingHeader(
          state: state,
          onPriceListChanged: (list) {
            unawaited(cubit.selectPriceList(list));
            controller?.setPriceListFilter(list.id);
          },
          priceCardsUnsupported: !PricingPriceCardsPrintAction.isSupported,
        ),
        gap,
        if (selectionMode && priceList != null) ...[
          ProductPricingVariantsBulkActions(
            state: state,
            cubit: cubit,
            rows: state.variants,
            allRows: cubit.state.variants,
            list: priceList,
            selectedIds: selectedIds ?? const {},
            controller: controller,
            scope: widget.scope,
          ),
          gap,
        ],
        ProductPricingOverviewSection(
          state: state,
          canManage: canManage,
          canViewCosts: canViewCosts,
          showLocalFilters: controller == null,
          selectedIds: selectedIds,
          onSelectionChanged: controller == null || !selectionMode
              ? null
              : (ids) {
                  cubit.setSelectedVariantIds(ids);
                  controller.setSelectedRowKeys({
                    ...controller.state.selectedRowKeys.where(
                      (key) => !key.startsWith('id:'),
                    ),
                    ...ids.map((id) => 'id:$id'),
                  });
                },
          rowActionsBuilder: rowActions == null || !canEditPrices
              ? null
              : (context, row) =>
                    rowActions.rowActions(context, row, state.variants),
        ),
        gap,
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
        ProductPricingSummary(state: state, canViewCosts: canViewCosts),
        gap,
        AppCollapsible(
          header: const AppText(
            ProductPricingKeys.listTools,
            type: AppTextType.titleMedium,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
