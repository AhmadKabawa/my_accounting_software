part of 'product_pricing_content.dart';

extension _ProductPricingContentSalesUnitsBody on _ProductPricingContentState {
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
         .map(SalesUnitsRowKey.tryParse)
        .whereType<SavedSalesUnitsRowKey>()
        .map((key) => key.id)
        .toSet();
    final canEditPrices = canManage && !state.showBaseCurrencyPrices;
    final priceList = state.selectedPriceList;
    final selectedPriceListIds = controller?.state.query.priceListIds ?? const <int>{};
    final hasSinglePriceList = selectedPriceListIds.length == 1;
    if (canEditPrices &&
        priceList != null &&
        !widget.scope.salesUnitsPrimaryActions.containsKey(SalesUnitsTab.price)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.scope.setSalesUnitsPrimaryAction(SalesUnitsTab.price, () {
          final current = cubit.state;
          final currentList = current.selectedPriceList;
          final selected = controller?.state.selectedRowKeys
                  .map(SalesUnitsRowKey.tryParse)
                  .whereType<SavedSalesUnitsRowKey>()
                  .map((key) => key.id)
                  .toList() ??
              const <int>[];
          if (selected.isEmpty || currentList == null) return;
          ProductPricingDialogs.editPrice(
            context,
            selected,
            current.variants,
            currentList,
            current.currencyDecimalPlaces,
            current.currencyRoundingMethod,
            current.currencyRoundingIncrement,
            current.exchangeRate,
            current.exchangeRateIsPriceToBase,
          );
        });
      });
    }
    final rowActions = priceList == null || !hasSinglePriceList
        ? null
        : ProductPricingVariantRowActions(
            state: state,
            canManage: canEditPrices,
            canViewCosts: canViewCosts,
            canManageCosts: canManageCosts,
            modelPrice: modelPrice,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          selectedPriceListIds: selectedPriceListIds,
          onPriceListIdsChanged: (ids) {
            controller?.setPriceListFilter(ids);
            if (ids.length == 1) {
              final selectedList = state.priceLists
                  .where((list) => list.id == ids.first)
                  .firstOrNull;
              if (selectedList != null) unawaited(cubit.selectPriceList(selectedList));
            }
          },
          priceCardsUnsupported: !PricingPriceCardsPrintAction.isSupported,
        ),
        gap,
        if (selectionMode && priceList != null && hasSinglePriceList) ...[
          ProductPricingVariantsBulkActions(
            state: state,
            cubit: cubit,
            rows: state.variants,
            allRows: cubit.state.variants,
            list: priceList,
            selectedIds: selectedIds ?? const {},
            controller: controller,
            scope: widget.scope,
            chooseTargetList: selectedPriceListIds.isEmpty,
          ),
          gap,
        ],
        ProductPricingOverviewSection(
          state: state,
          canManage: canManage,
          canViewCosts: canViewCosts,
          showLocalFilters: false,
          selectedIds: selectedIds,
          onSelectionChanged: controller == null || !selectionMode
              ? null
              : (ids) {
                  cubit.setSelectedVariantIds(ids);
                  controller.setSelectedRowKeys({
                    ...controller.state.selectedRowKeys.where(
                      (key) => SalesUnitsRowKey.tryParse(key) is DraftSalesUnitsRowKey,
                    ),
                    ...ids.map((id) => SavedSalesUnitsRowKey(id).value),
                  });
                },
          rowActionsBuilder: rowActions == null || (!canEditPrices && !canManageCosts && !canViewCosts)
              ? null
              : (context, row) =>
                    rowActions.build(context, row, state.variants),
          tableController: widget.scope.salesUnitsTableController,
          salesUnitsQuery: controller?.state.query,
          pendingDraftRows: widget.scope.latestPreviewSlice<VariantsPreviewSlice>()?.values ?? const [],
          colorNamesByKey: SalesUnitsVariantLabels.colors(widget.scope),
          sizeNamesById: SalesUnitsVariantLabels.sizes(widget.scope),
        ),
        gap,
        ProductPricingSuccessBanner(state: state),
        AppText(
          SalesUnitsKeys.immediateSaveNotice,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.onSurfaceVariant,
        ),
        if (pendingNewVariants > 0) ...[
          InlineBanner(
            messageKey: SalesUnitsKeys.pendingNewVariantsBanner,
            messageArgs: {'count': pendingNewVariants.toString()},
            variant: InlineBannerVariant.info,
          ),
          AppText(
            ProductPricingKeys.draftUnsavedIndicator,
            type: AppTextType.labelSmall,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
          AppButton(
            ProductPricingKeys.saveProductNow,
            onPressed: widget.scope.onSave == null
                ? null
                : () => unawaited(widget.scope.onSave!()),
          ),
        ],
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
            ],
          ),
        ),
        ProductPricingRulesManagementSection(
          productId: widget.scope.productId!,
          priceLists: state.priceLists,
          applicableRuleIds: state.applicableRules.map((rule) => rule.ruleId).toSet(),
          canManage: canManage,
        ),
      ],
    );
  }
}
