import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart';

class ProductMarketCostDialog {
  static Future<void> add(
    BuildContext context,
    List<int> ids,
    List<ProductPricingCurrency> currencies,
  ) async {
    if (ids.isEmpty || currencies.isEmpty) return;
    final values = await showAppFormDialog<Map<String, String>>(
      context,
      (_) => MarketCostForm(ids: ids, currencies: currencies),
    );
    if (values == null || !context.mounted) return;
    final cubit = context.read<ProductPricingCubit>();
    final rows = _buildPreview(context, cubit.state, ids, values);
    final confirmed = await showAppFormDialog<bool>(
      context,
      (_) =>
          MarketCostImpactPreviewDialog(rows: rows, affectedCount: ids.length),
    );
    if (confirmed != true || !context.mounted) return;
    await cubit.setVariantsMarketCost(
      ids,
      values['amount']!,
      int.parse(values['currency']!),
      values['reason']!,
    );
  }

  static List<MarketCostImpactRow> _buildPreview(
    BuildContext context,
    ProductPricingState state,
    List<int> ids,
    Map<String, String> values,
  ) {
    final base = state.baseCurrency;
    final list = state.selectedPriceList;
    if (base == null || list == null) {
      return [
        for (final id in ids)
          MarketCostImpactRow(
            variantId: id,
            sku:
                state.variants
                    .where((row) => row.variantId == id)
                    .firstOrNull
                    ?.sku ??
                id.toString(),
            currentPrice: ProductPricingKeys.notAvailable.tr(context: context),
            projectedPrice: ProductPricingKeys.notAvailable.tr(
              context: context,
            ),
            status: ProductPricingKeys.marketCostPreviewUnavailable.tr(
              context: context,
            ),
          ),
      ];
    }
    final inputCurrencyId = int.parse(values['currency']!);
    final amount = Decimal.parse(values['amount']!);
    Decimal? inputToBase;
    if (inputCurrencyId == base.id) {
      inputToBase = Decimal.fromInt(1);
    } else {
      final now = DateTime.now().toUtc();
      final rates =
          state.approvedExchangeRates
              .where(
                (rate) =>
                    !rate.rateDate.toUtc().isAfter(now) &&
                    ((rate.fromCurrencyId == inputCurrencyId &&
                            rate.toCurrencyId == base.id) ||
                        (rate.fromCurrencyId == base.id &&
                            rate.toCurrencyId == inputCurrencyId)),
              )
              .toList()
            ..sort((a, b) => b.rateDate.compareTo(a.rateDate));
      if (rates.isNotEmpty) {
        final rate = Decimal.parse(rates.first.rate);
        inputToBase = rates.first.fromCurrencyId == inputCurrencyId
            ? rate
            : (Decimal.fromInt(1) / rate).toDecimal(
                scaleOnInfinitePrecision: 18,
              );
      }
    }
    Decimal? basePerList;
    if (list.currencyId == base.id) {
      basePerList = Decimal.fromInt(1);
    } else if (state.exchangeRate != null) {
      final rate = Decimal.parse(state.exchangeRate!);
      if (rate > Decimal.zero) {
        basePerList = state.exchangeRateIsPriceToBase
            ? rate
            : (Decimal.fromInt(1) / rate).toDecimal(
                scaleOnInfinitePrecision: 18,
              );
      }
    }
    final listCurrency = state.currenciesById[list.currencyId];
    final baseCost = inputToBase == null ? null : amount * inputToBase;
    final rows = <MarketCostImpactRow>[];
    for (final id in ids) {
      final variant = state.variants
          .where((row) => row.variantId == id)
          .firstOrNull;
      if (variant == null) continue;
      final rule = state.rulePrices
          .where((row) => row.variantId == id)
          .firstOrNull;
      final currentAmount = variant.effectivePrice ?? rule?.rulePrice;
      final current = currentAmount == null || listCurrency == null
          ? ProductPricingKeys.notAvailable.tr(context: context)
          : ProductPricingFormatters.formatLookupMoney(
              context,
              currentAmount,
              listCurrency,
            );
      var projected = ProductPricingKeys.notAvailable.tr(context: context);
      String status;
      if (variant.manualPrice != null) {
        status = ProductPricingKeys.marketCostManualUnchanged.tr(
          context: context,
        );
      } else if (rule?.ruleCostBasis == 'average') {
        status = ProductPricingKeys.marketCostAverageUnchanged.tr(
          context: context,
        );
      } else if (state.rulePricingUnavailable) {
        status = ProductPricingKeys.marketCostPreviewUnavailable.tr(
          context: context,
        );
      } else if (rule == null) {
        status = ProductPricingKeys.marketCostNoRule.tr(context: context);
      } else if (baseCost == null ||
          basePerList == null ||
          listCurrency == null ||
          rule.rulePercentage == null) {
        status = ProductPricingKeys.marketCostPreviewUnavailable.tr(
          context: context,
        );
      } else {
        final percentage =
            (Decimal.parse(rule.rulePercentage!) / Decimal.fromInt(100))
                .toDecimal(scaleOnInfinitePrecision: 18);
        final baseSellingPrice = switch (rule.ruleMethod) {
          'markup' => baseCost * (Decimal.fromInt(1) + percentage),
          'margin' when percentage < Decimal.fromInt(1) =>
            (baseCost / (Decimal.fromInt(1) - percentage)).toDecimal(
              scaleOnInfinitePrecision: 18,
            ),
          _ => null,
        };
        if (baseSellingPrice == null) {
          status = ProductPricingKeys.marketCostPreviewUnavailable.tr(
            context: context,
          );
        } else {
          projected = ProductPricingFormatters.formatLookupMoney(
            context,
            (baseSellingPrice / basePerList)
                .toDecimal(scaleOnInfinitePrecision: 18)
                .toString(),
            listCurrency,
          );
          status = ProductPricingKeys.marketCostEstimated.tr(context: context);
        }
      }
      rows.add(
        MarketCostImpactRow(
          variantId: id,
          sku: variant.sku,
          currentPrice: current,
          projectedPrice: projected,
          status: status,
        ),
      );
    }
    return rows;
  }
}
