import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

part 'pricing_control_panel_bodies.part.dart';
part 'pricing_control_panel_accounting_cost.part.dart';

Widget _withTargetPriceList(
  ValueNotifier<int?> selectedId,
  List<ProductPricingPriceList> lists,
  Widget Function(ProductPricingPriceList list) builder,
) => ValueListenableBuilder<int?>(
  valueListenable: selectedId,
  builder: (context, id, _) {
    final list = lists.where((item) => item.id == id).firstOrNull;
    return list == null
        ? const AppText(SalesUnitsPanelKeys.choosePriceList)
        : builder(list);
  },
);

class _PriceListTargetPicker extends StatelessWidget {
  const _PriceListTargetPicker({required this.lists, required this.selectedId});
  final List<ProductPricingPriceList> lists;
  final ValueNotifier<int?> selectedId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(SalesUnitsPanelKeys.choosePriceList),
      ValueListenableBuilder<int?>(
        valueListenable: selectedId,
        builder: (context, id, _) => AppChipSelect<int>(
          searchable: true,
          multiple: false,
          options: [
            for (final item in lists)
              AppChipOption(value: item.id, label: item.name),
          ],
          selected: id == null ? const {} : {id},
          onChanged: (values) => selectedId.value = values.firstOrNull,
        ),
      ),
    ],
  );
}

List<int> _savedIds(SalesUnitsActionPlan plan) => [
  for (final target in plan.targets)
    if (target.key is SavedSalesUnitsRowKey)
      (target.key as SavedSalesUnitsRowKey).id,
];

void openPricingControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required ProductPricingCubit cubit,
  required List<ProductVariantPricing> rows,
  required ProductPricingPriceList list,
  SalesUnitsAction? action,
  bool chooseTargetList = false,
}) {
  final selectedTargetListId = ValueNotifier<int?>(chooseTargetList ? null : list.id);
  scope.desktopSidePanel.value = (context) => AppDetailsPanel(
    titleKey: SalesUnitsKeys.panelTitle,
    closeLabelKey: SalesUnitsKeys.panelClose,
    onClose: () {
      selectedTargetListId.dispose();
      scope.desktopSidePanel.value = null;
      if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
    },
    child: SalesUnitsControlPanel(
      controller: controller,
      initialAction: action,
      header: chooseTargetList
          ? _PriceListTargetPicker(lists: cubit.state.priceLists, selectedId: selectedTargetListId)
          : null,
      items: [
        for (final row in rows)
          SalesUnitsPanelItem(
            row: SalesUnitsSelectionRow(
              key: SavedSalesUnitsRowKey(row.variantId),
              colorKey: row.colorName,
            ),
            label: [row.colorName, row.sizeName].nonNulls.join(' · '),
            color: row.colorName,
            size: row.sizeName,
            isVisible: row.isActive,
            isMissing: row.effectivePrice == null || row.effectivePrice!.trim().isEmpty,
          ),
      ],
      tasks: [
        SalesUnitsPanelTask(
          action: SalesUnitsAction.price,
          labelKey: SalesUnitsKeys.tabPrice,
          body: (plan) => _withTargetPriceList(
            selectedTargetListId,
            cubit.state.priceLists,
            (target) => _PriceBody(
              count: plan.targets.length,
              onApply: plan.canRun
                  ? (amount) => cubit.setPrice(
                      _savedIds(plan),
                      amount,
                      currencyId: target.currencyId,
                      priceListId: target.id,
                    )
                  : null,
            ),
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.completeMissing,
          labelKey: SalesUnitsKeys.completePrices,
          body: (plan) {
            final missingIds = [
              for (final row in rows)
                if (_savedIds(plan).contains(row.variantId) &&
                    (row.effectivePrice == null || row.effectivePrice!.trim().isEmpty))
                  row.variantId,
            ];
            return _withTargetPriceList(
              selectedTargetListId,
              cubit.state.priceLists,
              (target) => _PriceBody(
                count: missingIds.length,
                onApply: plan.canRun && missingIds.isNotEmpty
                    ? (amount) => cubit.setPrice(
                        missingIds,
                        amount,
                        currencyId: target.currencyId,
                        priceListId: target.id,
                      )
                    : null,
              ),
            );
          },
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.percentage,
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
          labelKey: ProductPricingKeys.clearAutomatic,
          body: (plan) => _withTargetPriceList(
            selectedTargetListId,
            cubit.state.priceLists,
            (target) => _ClearAutomaticBody(
              count: plan.targets.length,
              listName: target.name,
              onApply: plan.canRun
                  ? () => cubit.clearAutomatic(_savedIds(plan), priceListId: target.id)
                  : null,
            ),
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.marketCost,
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
          labelKey: ProductPricingKeys.copyModelPrice,
          body: (plan) => _withTargetPriceList(
            selectedTargetListId,
            cubit.state.priceLists,
            (target) => _PriceBody(
              count: plan.targets.length,
              initialAmount: ProductPricingFormatters.inferModelPrice(cubit.state.variants) ?? '',
              onApply: plan.canRun
                  ? (amount) => cubit.setPrice(
                      _savedIds(plan),
                      amount,
                      currencyId: target.currencyId,
                      priceListId: target.id,
                    )
                  : null,
            ),
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.accountingCost,
          labelKey: ProductPricingKeys.editCost,
          body: (plan) => _AccountingCostBody(
            count: plan.targets.length,
            currencyId: cubit.state.baseCurrency?.id,
            onApply: plan.canRun && cubit.state.baseCurrency != null
                ? (amount, reason) async {
                    for (final id in _savedIds(plan)) {
                      await cubit.setVariantCost(
                        id,
                        amount,
                        cubit.state.baseCurrency!.id,
                        reason,
                      );
                    }
                  }
                : null,
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.priceCards,
          labelKey: ProductPricingKeys.priceCards,
          body: (plan) => _withTargetPriceList(
            selectedTargetListId,
            cubit.state.priceLists,
            (target) => plan.canRun && plan.targets.isNotEmpty
                ? PricingPriceCardsPrintAction.inline(
                    context,
                    scope: scope,
                    state: cubit.state.copyWith(
                      selectedPriceList: target,
                      variants: rows.where((row) => _savedIds(plan).contains(row.variantId)).toList(),
                    ),
                  )
                : const AppText(SalesUnitsKeys.panelNoTargets),
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.marketCostHistory,
          labelKey: ProductPricingKeys.marketCostHistory,
          body: (plan) => _MarketCostHistoryBody(
            cubit: cubit,
            variantIds: _savedIds(plan),
          ),
        ),
      ],
    ),
  );
}

