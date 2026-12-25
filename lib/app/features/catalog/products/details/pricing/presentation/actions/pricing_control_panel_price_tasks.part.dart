part of 'pricing_control_panel_action.dart';

List<SalesUnitsPanelTask> _priceTasks(
  BuildContext context,
  ProductDetailsScope scope,
  ProductPricingCubit cubit,
  List<ProductVariantPricing> rows,
  int? selectedTargetListId,
) => [
  SalesUnitsPanelTask(
    action: SalesUnitsAction.price,
    pinsExecution: true,
    labelKey: SalesUnitsKeys.tabPrice,
    body: (plan) => _withTargetPriceList(
      selectedTargetListId,
      cubit.state.priceLists,
      (target) => _PriceBody(
        count: plan.targets.length,
        currencies: _activeCurrencies(cubit),
        listCurrencyId: target.currencyId,
        onApply: plan.canRun
            ? (amount, currencyId) => cubit.setPrice(
                _savedIds(plan),
                amount,
                currencyId: currencyId,
                priceListId: target.id,
              )
            : null,
      ),
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.completeMissing,
    pinsExecution: true,
    labelKey: SalesUnitsKeys.completePrices,
    body: (plan) {
      final missingIds = [
        for (final row in rows)
          if (_savedIds(plan).contains(row.variantId) &&
              (row.effectivePrice == null ||
                  row.effectivePrice!.trim().isEmpty))
            row.variantId,
      ];
      return _withTargetPriceList(
        selectedTargetListId,
        cubit.state.priceLists,
        (target) => _PriceBody(
          count: missingIds.length,
          currencies: _activeCurrencies(cubit),
          listCurrencyId: target.currencyId,
          onApply: plan.canRun && missingIds.isNotEmpty
              ? (amount, currencyId) => cubit.setPrice(
                  missingIds,
                  amount,
                  currencyId: currencyId,
                  priceListId: target.id,
                )
              : null,
        ),
      );
    },
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.percentage,
    pinsExecution: true,
    labelKey: ProductPricingKeys.percentageChange,
    body: (plan) => _withTargetPriceList(
      selectedTargetListId,
      cubit.state.priceLists,
      (target) => _PercentageBody(
        count: plan.targets.length,
        listName: target.name,
        onApply: plan.canRun
            ? (value) => cubit.changePricesByPercentage(
                _savedIds(plan),
                target.id,
                value,
              )
            : null,
      ),
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.copyFromList,
    pinsExecution: true,
    labelKey: ProductPricingKeys.copyFromList,
    body: (plan) => _withTargetPriceList(
      selectedTargetListId,
      cubit.state.priceLists,
      (target) => _CopyFromListBody(
        lists: cubit.state.priceLists,
        targetListId: target.id,
        count: plan.targets.length,
        onApply: plan.canRun
            ? (sourceId) => cubit.copyPricesFromList(
                _savedIds(plan),
                sourcePriceListId: sourceId,
                targetPriceListId: target.id,
              )
            : null,
      ),
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.clearAutomatic,
    pinsExecution: true,
    labelKey: ProductPricingKeys.clearAutomatic,
    body: (plan) => _withTargetPriceList(
      selectedTargetListId,
      cubit.state.priceLists,
      (target) => _ClearAutomaticBody(
        count: plan.targets.length,
        listName: target.name,
        onApply: plan.canRun
            ? () =>
                  cubit.clearAutomatic(_savedIds(plan), priceListId: target.id)
            : null,
      ),
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.marketCost,
    pinsExecution: true,
    labelKey: ProductPricingKeys.marketCost,
    body: (plan) => _MarketCostBody(
      count: plan.targets.length,
      currencyId: cubit.state.baseCurrency?.id,
      onApply: plan.canRun && cubit.state.baseCurrency != null
          ? (amount, reason) => cubit.setVariantsMarketCost(
              _savedIds(plan),
              amount,
              cubit.state.baseCurrency!.id,
              reason,
            )
          : null,
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.copyModelPrice,
    pinsExecution: true,
    labelKey: ProductPricingKeys.copyModelPrice,
    body: (plan) => _withTargetPriceList(
      selectedTargetListId,
      cubit.state.priceLists,
      (target) => _PriceBody(
        count: plan.targets.length,
        initialAmount:
            ProductPricingFormatters.inferModelPrice(cubit.state.variants) ??
            '',
        currencies: _activeCurrencies(cubit),
        listCurrencyId: target.currencyId,
        onApply: plan.canRun
            ? (amount, currencyId) => cubit.setPrice(
                _savedIds(plan),
                amount,
                currencyId: currencyId,
                priceListId: target.id,
              )
            : null,
      ),
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.accountingCost,
    pinsExecution: true,
    labelKey: ProductPricingKeys.editCost,
    body: (plan) => _AccountingCostBody(
      count: plan.targets.length,
      variantIds: _savedIds(plan),
      currency: cubit.state.baseCurrency,
      cubit: cubit,
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.priceCards,
    pinsExecution: true,
    labelKey: ProductPricingKeys.priceCards,
    body: (plan) => _withTargetPriceList(
      selectedTargetListId,
      cubit.state.priceLists,
      (target) => plan.canRun && PricingPriceCardsPrintAction.isSupported
          ? PricingPriceCardsPrintAction.inline(
              context,
              scope: scope,
              state: cubit.state.copyWith(
                selectedPriceList: target,
                variants: rows
                    .where((row) => _savedIds(plan).contains(row.variantId))
                    .toList(),
              ),
            )
          : const SalesUnitsPanelForm(
              children: [AppText(SalesUnitsKeys.panelNoTargets)],
            ),
    ),
  ),
  SalesUnitsPanelTask(
    action: SalesUnitsAction.marketCostHistory,
    pinsExecution: true,
    labelKey: ProductPricingKeys.marketCostHistory,
    body: (plan) =>
        _MarketCostHistoryBody(cubit: cubit, variantIds: _savedIds(plan)),
  ),
];
