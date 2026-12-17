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
    final registerPriceOpener =
        widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] == null;
    widget.scope.salesUnitsAlertsOpeners[SalesUnitsTab.price] = () {
      final current = cubit.state;
      widget.scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
      widget.scope.desktopSidePanel.value = (panelContext) =>
          _buildProductPriceAlertsPanel(panelContext, current);
    };
    widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] = (action) {
      final current = cubit.state;
      final activeController = widget.scope.salesUnitsViewController;
      final currentList = current.selectedPriceList;
      if (currentList == null || activeController == null) return;
      openPricingControlPanel(
        scope: widget.scope,
        controller: activeController,
        cubit: cubit,
        rows: current.variants,
        list: currentList,
        action: action,
        chooseTargetList: activeController.state.query.priceListIds.length != 1,
      );
    };
    if (registerPriceOpener) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.scope.salesUnitsPrimaryActionsRevision.value++;
      });
    }
    if (canEditPrices &&
        priceList != null &&
        !widget.scope.salesUnitsPrimaryActions.containsKey(SalesUnitsTab.price)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.scope.setSalesUnitsPrimaryAction(SalesUnitsTab.price, () {
          final current = cubit.state;
          final currentList = current.selectedPriceList;
          final activeController = controller;
          if (currentList == null || activeController == null) return;
          openPricingControlPanel(
            scope: widget.scope,
            controller: activeController,
            cubit: cubit,
            rows: current.variants,
            list: currentList,
            action: SalesUnitsAction.price,
            chooseTargetList: activeController.state.query.priceListIds.length != 1,
          );
        });
      });
    }
    final rowActions = priceList == null || controller?.state.query.priceListIds.length != 1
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
          assignments: state.ruleAssignments,
          canManage: canManage,
        ),
        if (controller != null)
          SalesUnitsSelectionBar(
            controller: controller,
            onOpen: (action) =>
                widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price]?.call(action),
          ),
      ],
    );
  }
}
