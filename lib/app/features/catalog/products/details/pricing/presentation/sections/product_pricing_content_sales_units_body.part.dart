part of 'product_pricing_content.dart';

extension _ProductPricingContentSalesUnitsBody on _ProductPricingContentState {

  Widget _buildProductPriceAlertsPanel(
    BuildContext context,
    ProductPricingState state,
  ) {
    return Padding(
      padding: EdgeInsets.all(context.ui.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            ProductPricingKeys.alertsPanelTitle,
            type: AppTextType.titleMedium,
          ),
          SizedBox(height: context.ui.spacing.sm),
          if (state.priceAlerts.isEmpty)
            AppText(
              state.priceAlertsUnavailable
                  ? ProductPricingKeys.alertsUnavailable
                  : ProductPricingKeys.noPriceAlerts,
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: state.priceAlerts.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final alert = state.priceAlerts[index];
                  final matchingLists = state.priceLists
                      .where((list) => list.id == alert.priceListId);
                  final priceListName = matchingLists.isEmpty
                      ? alert.priceListId.toString()
                      : matchingLists.first.name;
                  final title = switch (alert.alertType) {
                    'below_cost' => ProductPricingKeys.alertBelowCost.tr(
                        context: context,
                      ),
                    'below_margin' => ProductPricingKeys.alertBelowMargin.tr(
                        context: context,
                      ),
                    'rule_difference' =>
                      ProductPricingKeys.alertRuleDifference.tr(
                        context: context,
                      ),
                    _ => ProductPricingKeys.alertCheckSkipped.tr(
                        context: context,
                      ),
                  };
                  final detail = [
                    priceListName,
                    '#${alert.variantId}',
                    alert.status,
                  ].join(' · ');
                  return ListTile(
                    dense: true,
                    title: Text(title),
                    subtitle: Text(detail),
                    trailing: alert.difference == null && alert.effectivePrice == null
                        ? null
                        : Text(alert.difference ?? alert.effectivePrice!),
                  );
                },
              ),
            ),
        ],
      ),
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
         .map(SalesUnitsRowKey.tryParse)
        .whereType<SavedSalesUnitsRowKey>()
        .map((key) => key.id)
        .toSet();
    final canEditPrices = canManage && !state.showBaseCurrencyPrices;
    final priceList = state.selectedPriceList;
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
    final rowActions = priceList == null || controller?.state.query.priceListIds.length != 1
        ? null
        : ProductPricingVariantRowActions(
            state: state,
            canManage: canEditPrices,
            canViewCosts: canViewCosts,
            canManageCosts: canManageCosts,
            modelPrice: modelPrice,
          );
    final registerPriceOpener =
        widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] == null;
    widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] = (action) {
        widget.scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
        widget.scope.desktopSidePanel.value = (panelContext) {
          if (action == null) return _buildProductPriceAlertsPanel(panelContext, state);
          return ProductPricingSalesUnitsSplitButton(
            scope: widget.scope,
            state: state,
            canManage: canManage,
            canViewCatalog: canViewCatalog,
            canManageCosts: canManageCosts,
            onPrintPriceCards: PricingPriceCardsPrintAction.isSupported
                ? () => PricingPriceCardsPrintAction.show(
                    panelContext,
                    scope: widget.scope,
                    state: state,
                  )
                : null,
          );
        };
      };
    if (registerPriceOpener) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.scope.salesUnitsPrimaryActionsRevision.value++;
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductPricingHeader(
          state: state,
          selectedPriceListIds: controller?.state.query.priceListIds ?? const <int>{},
          onPriceListIdsChanged: (ids) => controller?.setPriceListFilter(ids),
          onOpenAlerts: widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price] == null
              ? null
              : () => widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.price]?.call(null),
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
            chooseTargetList: controller?.state.query.priceListIds.length != 1,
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
