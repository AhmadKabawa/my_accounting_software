part of 'product_sales_units_primary_header.dart';

extension _QuantityPanel on _ProductSalesUnitsPrimaryHeaderState {
  void _registerQuantityLabelsOpener(ProductPricingCubit cubit) {
    final owner = scope;
    final controller = owner.salesUnitsViewController;
    if (controller == null ||
        owner.salesUnitsPanelOpeners[SalesUnitsTab.quantity] != null) {
      return;
    }
    void openLabels(SalesUnitsAction? action) {
      owner.desktopSidePanelMode.value = SalesUnitsSidePanelMode.tasks;
      controller.panelAction = SalesUnitsAction.labels;
      owner.desktopSidePanel.value = (panelContext) =>
          BlocBuilder<ProductPricingCubit, ProductPricingState>(
            bloc: cubit,
            buildWhen: (previous, current) =>
                previous.variants != current.variants,
            builder: (context, state) {
              final visible =
                  owner.salesUnitsTableController?.visibleRowKeysFor(
                    SalesUnitsTab.quantity,
                  ) ??
                  const <String>{};
              return AppDetailsPanel(
                flexibleBody: true,
                titleKey: SalesUnitsKeys.panelTitle,
                closeLabelKey: SalesUnitsKeys.closeDetails,
                onClose: () => owner.desktopSidePanel.value = null,
                child: SalesUnitsControlPanel(
                  controller: controller,
                  tab: SalesUnitsTab.quantity,
                  initialAction: SalesUnitsAction.labels,
                  items: [
                    for (final row in state.variants)
                      SalesUnitsPanelItem(
                        row: SalesUnitsSelectionRow(
                          key: SavedSalesUnitsRowKey(row.variantId),
                        ),
                        label: row.sku,
                        color: row.colorName,
                        size: row.sizeName,
                        isVisible: visible.contains(
                          SavedSalesUnitsRowKey(row.variantId).value,
                        ),
                        isMissing: row.quantityOnHand == null,
                      ),
                  ],
                  tasks: [
                    SalesUnitsPanelTask(
                      action: SalesUnitsAction.labels,
                      labelKey: SalesUnitsShellKeys.primaryLabels,
                      pinsExecution: true,
                      body: (plan) {
                        if (!PricingPriceCardsPrintAction.isSupported) {
                          return const SalesUnitsPanelForm(
                            children: [
                              AppText(ProductPricingKeys.priceCardsUnsupported),
                            ],
                          );
                        }
                        final selected = plan.targets
                            .map((row) => row.key)
                            .whereType<SavedSalesUnitsRowKey>()
                            .map((key) => key.id)
                            .toSet();
                        final rows = controller.state.selectedRowKeys.isEmpty
                            ? state.variants
                            : state.variants
                                  .where(
                                    (row) => selected.contains(row.variantId),
                                  )
                                  .toList();
                        if (rows.isEmpty)
                          return const SalesUnitsPanelForm(children: []);
                        return PricingPriceCardsPrintAction.inline(
                          panelContext,
                          scope: owner,
                          priceCards: false,
                          cubit: cubit,
                          state: state.copyWith(variants: rows),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          );
    }

    _quantityLabelsOpener = openLabels;
    owner.salesUnitsPanelOpeners[SalesUnitsTab.quantity] = openLabels;
  }
}
