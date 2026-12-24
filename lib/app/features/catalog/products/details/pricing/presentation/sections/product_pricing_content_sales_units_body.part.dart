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
    final pendingNewVariants =
        widget.scope
            .latestPreviewSlice<VariantsPreviewSlice>()
            ?.values
            .where((row) => row['id'] == null)
            .length ??
        0;
    final gap = SizedBox(height: context.ui.spacing.md);
    final cubit = context.read<ProductPricingCubit>();
    final controller = widget.scope.salesUnitsViewController;
    final canEditPrices = canManage && !state.showBaseCurrencyPrices;
    final priceList = state.selectedPriceList;
    final actions = {
      if (canEditPrices) ...[
        SalesUnitsAction.price,
        SalesUnitsAction.completeMissing,
        SalesUnitsAction.percentage,
        SalesUnitsAction.copyFromList,
        SalesUnitsAction.clearAutomatic,
        SalesUnitsAction.copyModelPrice,
        SalesUnitsAction.marketCost,
      ],
      if (canManageCosts && AppConfig.workPanelCostBatch)
        SalesUnitsAction.accountingCost,
      if (canViewCosts) SalesUnitsAction.marketCostHistory,
      if (PricingPriceCardsPrintAction.isSupported) SalesUnitsAction.priceCards,
    };
    widget.scope.salesUnitsAvailableActions[SalesUnitsTab.price] = actions;
    final registerPriceOpener =
        widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] == null;
    widget.scope.salesUnitsAlertsOpeners[SalesUnitsTab.price] = () {
      final current = cubit.state;
      widget.scope.desktopSidePanelMode.value =
          SalesUnitsSidePanelMode.bulkEdit;
      widget.scope.desktopSidePanel.value = (panelContext) =>
          _buildProductPriceAlertsPanel(panelContext, current);
    };
    widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] = (action) {
      final current = cubit.state;
      final activeController = widget.scope.salesUnitsViewController;
      final currentList = current.selectedPriceList;
      if (currentList == null || activeController == null || actions.isEmpty)
        return;
      openPricingControlPanel(
        scope: widget.scope,
        controller: activeController,
        cubit: cubit,
        rows: current.variants,
        list: currentList,
        action: action,
        allowedActions: actions,
        chooseTargetList:
            activeController
                .queryFor(SalesUnitsTab.price)
                .priceListIds
                .length !=
            1,
      );
    };
    if (registerPriceOpener) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.scope.salesUnitsPanelOpenersRevision.value++;
      });
    }
    final rowActions = priceList == null
        ? null
        : ProductPricingVariantRowActions(
            state: state,
            scope: widget.scope,
            controller: controller,
            canManage: canEditPrices,
            canViewCosts: canViewCosts,
            canManageCosts: canManageCosts,
            modelPrice: modelPrice,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductPricingProductLine(
          productId: widget.scope.productId!,
          priceList: priceList,
          variants: state.variants,
          onOpenScope: controller == null || priceList == null || !canEditPrices
              ? null
              : (ids) {
                  final rows = cubit.state.variants
                      .where((row) => ids.contains(row.variantId))
                      .toList();
                  if (rows.isEmpty) return;
                  controller.setSelectedRowKeys({
                    for (final row in rows)
                      SavedSalesUnitsRowKey(row.variantId).value,
                  });
                  openPricingControlPanel(
                    scope: widget.scope,
                    controller: controller,
                    cubit: cubit,
                    rows: rows,
                    list: priceList,
                    action: SalesUnitsAction.price,
                    allowedActions: const {SalesUnitsAction.price},
                  );
                },
          details: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.md,
            children: [
              ProductPricingOverviewSection(
                state: state,
                canManage: canManage,
                canViewCosts: canViewCosts,
                showLocalFilters: false,
                sharedSelectionEnabled: canManage || canViewCatalog,
                onPricePressed: controller == null || !canEditPrices
                    ? null
                    : (row, list) {
                        controller.setSelectedRowKeys({
                          SavedSalesUnitsRowKey(row.variantId).value,
                        });
                        openPricingControlPanel(
                          scope: widget.scope,
                          controller: controller,
                          cubit: cubit,
                          rows: cubit.state.variants,
                          list: list,
                          action: SalesUnitsAction.price,
                          allowedActions: actions,
                        );
                      },
                rowActionsBuilder:
                    rowActions == null ||
                        (!canEditPrices && !canManageCosts && !canViewCosts)
                    ? null
                    : (context, row) =>
                          rowActions.build(context, row, state.variants),
                tableController: widget.scope.salesUnitsTableController,
                salesUnitsQuery: controller?.queryFor(SalesUnitsTab.price),
                pendingDraftRows:
                    widget.scope
                        .latestPreviewSlice<VariantsPreviewSlice>()
                        ?.values ??
                    const [],
                colorNamesByKey: SalesUnitsVariantLabels.colors(widget.scope),
                sizeNamesById: SalesUnitsVariantLabels.sizes(widget.scope),
              ),
              ProductPricingRulesManagementSection(
                productId: widget.scope.productId!,
                priceLists: state.priceLists,
                applicableRuleIds: state.applicableRules
                    .map((rule) => rule.ruleId)
                    .toSet(),
                assignments: state.ruleAssignments,
                canManage: canManage,
                scope: widget.scope,
                onRefresh: cubit.load,
              ),
            ],
          ),
        ),
        gap,
        ProductPricingSuccessBanner(state: state),
        AppText(
          SalesUnitsKeys.immediateSaveNotice,
          type: SalesUnitsTextStyles.description,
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
            type: SalesUnitsTextStyles.secondary,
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
        ProductPricingSummary(state: state, canViewCosts: canViewCosts),
        gap,
        AppCollapsible(
          header: const AppText(
            ProductPricingKeys.listTools,
            type: SalesUnitsTextStyles.sectionTitle,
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
              ProductPricingRuleOutcomeBanner(state: state),
            ],
          ),
        ),
      ],
    );
  }
}
