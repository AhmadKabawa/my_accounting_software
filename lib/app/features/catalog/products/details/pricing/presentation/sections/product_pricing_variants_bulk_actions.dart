import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';

class ProductPricingVariantsBulkActions extends StatelessWidget {
  const ProductPricingVariantsBulkActions({
    super.key,
    required this.state,
    required this.cubit,
    required this.rows,
    required this.allRows,
    required this.list,
    required this.selectedIds,
    this.controller,
    this.scope,
    this.chooseTargetList = false,
  });

  final ProductPricingState state;
  final ProductPricingCubit cubit;
  final List<ProductVariantPricing> rows;
  final List<ProductVariantPricing> allRows;
  final ProductPricingPriceList list;
  final Set<int> selectedIds;
  final SalesUnitsViewController? controller;
  final ProductDetailsScope? scope;
  final bool chooseTargetList;

  Future<ProductPricingPriceList?> _targetList(BuildContext context) =>
      chooseTargetList
          ? _choosePriceList(
              context,
              state.priceLists,
              title: ProductPricingKeys.selectPriceListPrompt,
            )
          : Future.value(list);

  @override
  Widget build(BuildContext context) {
    final selectedRowKeys = controller?.state.selectedRowKeys ??
        selectedIds.map((id) => SavedSalesUnitsRowKey(id).value).toSet();
    final selectedDraftCount = selectedRowKeys
        .map(SalesUnitsRowKey.tryParse)
        .whereType<DraftSalesUnitsRowKey>()
        .length;
    final baseCurrency = state.baseCurrency;
    final eligibleCurrencyIds = <int>{if (baseCurrency != null) baseCurrency.id};
    if (baseCurrency != null) {
      final now = DateTime.now().toUtc();
      for (final rate in state.approvedExchangeRates) {
        if (rate.rateDate.toUtc().isAfter(now)) continue;
        if (rate.fromCurrencyId == baseCurrency.id) {
          eligibleCurrencyIds.add(rate.toCurrencyId);
        }
        if (rate.toCurrencyId == baseCurrency.id) {
          eligibleCurrencyIds.add(rate.fromCurrencyId);
        }
      }
    }
    final marketCostCurrencies = state.currenciesById.values
        .where((currency) => eligibleCurrencyIds.contains(currency.id))
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BulkActionBar(
    selectedCount: selectedRowKeys.length,
    hiddenSelectedCount: (controller?.state.selectedRowKeys ??
            selectedIds.map((id) => 'id:$id').toSet())
        .difference(rows.map((row) => 'id:${row.variantId}').toSet())
        .length,
    onClear: () {
      cubit.clearSelection();
      controller?.setSelectedRowKeys(const {});
    },
    clearLabelKey: ProductPricingKeys.deselect,
    pageSelectionState: rows.isNotEmpty && rows.every(
      (row) => selectedIds.contains(row.variantId),
    )
        ? PageSelectionState.all
        : rows.any((row) => selectedIds.contains(row.variantId))
            ? PageSelectionState.partial
            : PageSelectionState.none,
    onSelectPage: (select) {
      final nextKeys = Set<String>.from(
        controller?.state.selectedRowKeys ??
            selectedIds.map((id) => 'id:$id').toSet(),
      );
      final visibleKeys = rows.map((row) => 'id:${row.variantId}').toSet();
      select ? nextKeys.addAll(visibleKeys) : nextKeys.removeAll(visibleKeys);
      controller?.setSelectedRowKeys(nextKeys);
      final nextIds = nextKeys
          .map(SalesUnitsRowKey.tryParse)
          .whereType<SavedSalesUnitsRowKey>()
          .map((key) => key.id)
          .toSet();
      cubit.setSelectedVariantIds(nextIds);
    },
    actions: [
      if (scope != null && PricingPriceCardsPrintAction.isSupported)
        BulkAction(
          labelKey: ProductPricingKeys.priceCards,
          icon: AppIcons.image,
          permission: const Permission('catalog.manage'),
          onRun: () => PricingPriceCardsPrintAction.show(
            context,
            scope: scope!,
            state: state.copyWith(
              variants: allRows
                  .where((row) => selectedIds.contains(row.variantId))
                  .toList(),
            ),
          ),
        ),
      if (scope?.readOnly != true) ...[
        BulkAction(
          labelKey: SalesUnitsKeys.completePrices,
          icon: AppIcons.sale,
          permission: const Permission('pricing.manage'),
          onRun: () async {
            final target = await _targetList(context);
            if (target == null || !context.mounted) return;
            final targetRows = state.pricesByPriceList[target.id] ?? allRows;
            final missing = targetRows
                .where((row) => selectedIds.contains(row.variantId) && SalesUnitsPriceFilters.hasNoPrice(row))
                .map((row) => row.variantId)
                .toList(growable: false);
            if (missing.isEmpty) return;
            await ProductPricingDialogs.editPrice(
              context, missing, targetRows, target,
              state.currenciesById[target.currencyId]?.decimalPlaces,
              state.currenciesById[target.currencyId]?.roundingMethod,
              state.currenciesById[target.currencyId]?.roundingIncrement,
              state.exchangeRate, state.exchangeRateIsPriceToBase,
            );
          },
        ),
        BulkAction(
          labelKey: ProductPricingKeys.setSelectedPrice,
          icon: AppIcons.edit,
          permission: const Permission('pricing.manage'),
          onRun: () async {
            final target = await _targetList(context);
            if (target == null || !context.mounted) return;
            final targetRows = state.pricesByPriceList[target.id] ?? allRows;
            await ProductPricingDialogs.editPrice(
              context, selectedIds.toList(), targetRows, target,
              state.currenciesById[target.currencyId]?.decimalPlaces,
              state.currenciesById[target.currencyId]?.roundingMethod,
              state.currenciesById[target.currencyId]?.roundingIncrement,
              state.exchangeRate, state.exchangeRateIsPriceToBase,
            );
          },
        ),
        BulkAction(
          labelKey: ProductPricingKeys.percentageChange,
          icon: AppIcons.edit,
          permission: const Permission('pricing.manage'),
          onRun: () async {
            final target = await _targetList(context);
            if (target == null || !context.mounted) return;
            final percentage = await _askPercentage(context);
            if (percentage == null || !context.mounted) return;
            final targetRows = state.pricesByPriceList[target.id] ?? allRows;
            final eligibleCount = targetRows
                .where((row) => selectedIds.contains(row.variantId) &&
                    row.effectivePrice != null && row.effectivePrice!.trim().isNotEmpty)
                .length;
            if (eligibleCount == 0) return;
            final confirmed = await showConfirmDialog(
              context,
              titleKey: ProductPricingKeys.percentageChange,
              messageKey: ProductPricingKeys.bulkPercentageImpact,
              messageArgs: {
                'count': eligibleCount.toString(),
                'percentage': percentage,
                'list': target.name,
              },
              severity: ConfirmDialogSeverity.warning,
            );
            if (!confirmed || !context.mounted) return;
            await cubit.changePricesByPercentage(
              selectedIds.toList(), target.id, percentage,
            );
          },
        ),
        BulkAction(
          labelKey: ProductPricingKeys.copyFromList,
          icon: AppIcons.copy,
          permission: const Permission('pricing.manage'),
          onRun: () async {
            final target = await _targetList(context);
            if (target == null || !context.mounted) return;
            final source = await _choosePriceList(
              context, state.priceLists,
              title: ProductPricingKeys.sourcePriceList,
              excludedId: target.id,
            );
            if (source == null || !context.mounted) return;
            final sourceRows = state.pricesByPriceList[source.id] ?? const <ProductVariantPricing>[];
            final copyCount = sourceRows
                .where((row) => selectedIds.contains(row.variantId) &&
                    row.effectivePrice != null && row.effectivePrice!.trim().isNotEmpty)
                .length;
            if (copyCount == 0) return;
            final confirmed = await showConfirmDialog(
              context,
              titleKey: ProductPricingKeys.copyFromList,
              messageKey: ProductPricingKeys.bulkCopyImpact,
              messageArgs: {
                'count': copyCount.toString(),
                'source': source.name,
                'target': target.name,
              },
              severity: ConfirmDialogSeverity.warning,
            );
            if (!confirmed || !context.mounted) return;
            await cubit.copyPricesFromList(
              selectedIds.toList(),
              sourcePriceListId: source.id,
              targetPriceListId: target.id,
            );
          },
        ),
        BulkAction(
          labelKey: ProductPricingKeys.clearAutomatic,
          icon: AppIcons.restartAlt,
          permission: const Permission('pricing.manage'),
          onRun: () async {
            final target = await _targetList(context);
            if (target == null || !context.mounted) return;
            final targetRows = state.pricesByPriceList[target.id] ?? allRows;
            await ProductPricingDialogs.clearAutomatic(
              context, selectedIds.toList(), targetRows, list: target,
            );
          },
        ),
        if (state.marketCostAvailable && marketCostCurrencies.isNotEmpty)
          BulkAction(
            labelKey: SalesUnitsKeys.addMarketCost,
            icon: AppIcons.cash,
            permission: const Permission('costs.manage'),
            onRun: () => ProductMarketCostDialog.add(
              context,
              selectedIds.toList(),
              marketCostCurrencies,
            ),
          ),
      ],
    ],
        ),
        if (selectedDraftCount > 0)
          InlineBanner(
            messageKey: SalesUnitsKeys.bulkDraftSkippedMessage,
            messageArgs: {'count': selectedDraftCount.toString()},
            variant: InlineBannerVariant.info,
          ),
      ],
    );
  }

}


Future<ProductPricingPriceList?> _choosePriceList(
  BuildContext context,
  List<ProductPricingPriceList> lists, {
  required AppKey title,
  int? excludedId,
}) async {
  final options = lists.where((item) => item.id != excludedId).toList(growable: false);
  if (options.isEmpty) return null;
  var selectedId = options.first.id;
  return showDialog<ProductPricingPriceList>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: Text(title.tr(context: dialogContext)),
        content: DropdownButtonFormField<int>(
          value: selectedId,
          isExpanded: true,
          items: [
            for (final option in options)
              DropdownMenuItem(
                value: option.id,
                child: Text('${option.name} · ${option.currencyCode}'),
              ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => selectedId = value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(ProductPricingKeys.cancel.tr(context: dialogContext)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              options.firstWhere((item) => item.id == selectedId),
            ),
            child: Text(ProductPricingKeys.confirm.tr(context: dialogContext)),
          ),
        ],
      ),
    ),
  );
}

Future<String?> _askPercentage(BuildContext context) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(ProductPricingKeys.percentageChange.tr(context: dialogContext)),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: InputDecoration(
          labelText: ProductPricingKeys.percentagePrompt.tr(context: dialogContext),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(ProductPricingKeys.cancel.tr(context: dialogContext)),
        ),
        FilledButton(
          onPressed: () {
            final value = num.tryParse(controller.text.trim());
            if (value == null || value <= -100 || value > 1000) return;
            Navigator.of(dialogContext).pop(controller.text.trim());
          },
          child: Text(ProductPricingKeys.confirm.tr(context: dialogContext)),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
