import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class ProductMarketCostDialog {
  static Future<void> add(BuildContext context, List<int> ids, List<ProductPricingCurrency> currencies) async {
    if (ids.isEmpty || currencies.isEmpty) return;
    final values = await showAppFormDialog<Map<String, String>>(
      context,
      (_) => _MarketCostForm(ids: ids, currencies: currencies),
    );
    if (values == null || !context.mounted) return;
    final cubit = context.read<ProductPricingCubit>();
    final rows = _buildPreview(context, cubit.state, ids, values);
    final confirmed = await showAppFormDialog<bool>(
      context,
      (_) => _MarketCostImpactPreviewDialog(rows: rows, affectedCount: ids.length),
    );
    if (confirmed != true || !context.mounted) return;
    await cubit.setVariantsMarketCost(
      ids,
      values['amount']!,
      int.parse(values['currency']!),
      values['reason']!,
    );
  }

  static List<_MarketCostImpactRow> _buildPreview(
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
          _MarketCostImpactRow(
            variantId: id,
            sku: state.variants.where((row) => row.variantId == id).firstOrNull?.sku ?? id.toString(),
            currentPrice: ProductPricingKeys.notAvailable.tr(context: context),
            projectedPrice: ProductPricingKeys.notAvailable.tr(context: context),
            status: ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context),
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
      final rates = state.approvedExchangeRates.where((rate) =>
        !rate.rateDate.toUtc().isAfter(now) &&
        ((rate.fromCurrencyId == inputCurrencyId && rate.toCurrencyId == base.id) ||
         (rate.fromCurrencyId == base.id && rate.toCurrencyId == inputCurrencyId))
      ).toList()..sort((a, b) => b.rateDate.compareTo(a.rateDate));
      if (rates.isNotEmpty) {
        final rate = Decimal.parse(rates.first.rate);
        inputToBase = rates.first.fromCurrencyId == inputCurrencyId
            ? rate
            : (Decimal.fromInt(1) / rate).toDecimal(scaleOnInfinitePrecision: 18);
      }
    }
    Decimal? basePerList;
    if (list.currencyId == base.id) {
      basePerList = Decimal.fromInt(1);
    } else if (state.exchangeRate != null) {
      final rate = Decimal.parse(state.exchangeRate!);
      basePerList = state.exchangeRateIsPriceToBase
          ? rate
          : (Decimal.fromInt(1) / rate).toDecimal(scaleOnInfinitePrecision: 18);
    }
    final listCurrency = state.currenciesById[list.currencyId];
    final baseCost = inputToBase == null ? null : amount * inputToBase;
    final rows = <_MarketCostImpactRow>[];
    for (final id in ids) {
      final variant = state.variants.where((row) => row.variantId == id).firstOrNull;
      if (variant == null) continue;
      final rule = state.rulePrices.where((row) => row.variantId == id).firstOrNull;
      final currentAmount = variant.effectivePrice ?? rule?.rulePrice;
      final current = currentAmount == null || listCurrency == null
          ? ProductPricingKeys.notAvailable.tr(context: context)
          : ProductPricingFormatters.formatLookupMoney(context, currentAmount, listCurrency);
      var projected = ProductPricingKeys.notAvailable.tr(context: context);
      late final String status;
      if (variant.manualPrice != null) {
        status = ProductPricingKeys.marketCostManualUnchanged.tr(context: context);
      } else if (rule?.ruleCostBasis == 'average') {
        status = ProductPricingKeys.marketCostAverageUnchanged.tr(context: context);
      } else if (state.rulePricingUnavailable || rule == null || baseCost == null ||
          basePerList == null || listCurrency == null || rule.rulePercentage == null) {
        status = ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context);
      } else {
        final percentage = (Decimal.parse(rule.rulePercentage!) / Decimal.fromInt(100))
            .toDecimal(scaleOnInfinitePrecision: 18);
        final baseSellingPrice = switch (rule.ruleMethod) {
          'markup' => baseCost * (Decimal.fromInt(1) + percentage),
          'margin' when percentage < Decimal.fromInt(1) =>
            (baseCost / (Decimal.fromInt(1) - percentage)).toDecimal(scaleOnInfinitePrecision: 18),
          _ => null,
        };
        if (baseSellingPrice == null) {
          status = ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context);
        } else {
          projected = ProductPricingFormatters.formatLookupMoney(
            context,
            (baseSellingPrice / basePerList).toDecimal(scaleOnInfinitePrecision: 18).toString(),
            listCurrency,
          );
          status = ProductPricingKeys.marketCostEstimated.tr(context: context);
        }
      }
      rows.add(_MarketCostImpactRow(
        variantId: id,
        sku: variant.sku,
        currentPrice: current,
        projectedPrice: projected,
        status: status,
      ));
    }
    return rows;
  }
}

class _MarketCostImpactRow {
  const _MarketCostImpactRow({
    required this.variantId,
    required this.sku,
    required this.currentPrice,
    required this.projectedPrice,
    required this.status,
  });
  final int variantId;
  final String sku;
  final String currentPrice;
  final String projectedPrice;
  final String status;
}

class _MarketCostImpactPreviewDialog extends StatelessWidget {
  const _MarketCostImpactPreviewDialog({
    required this.rows,
    required this.affectedCount,
  });
  final List<_MarketCostImpactRow> rows;
  final int affectedCount;

  @override
  Widget build(BuildContext context) {
    final manual = rows.where((row) => row.status == ProductPricingKeys.marketCostManualUnchanged.tr(context: context)).length;
    final average = rows.where((row) => row.status == ProductPricingKeys.marketCostAverageUnchanged.tr(context: context)).length;
    final projected = rows.where((row) => row.status == ProductPricingKeys.marketCostEstimated.tr(context: context)).length;
    final unavailable = rows.length - manual - average - projected;
    final summary = ProductPricingKeys.marketCostImpactSummary.tr(
      context: context,
      namedArgs: {
        'count': affectedCount.toString(),
        'manual': manual.toString(),
        'average': average.toString(),
        'projected': projected.toString(),
        'unavailable': unavailable.toString(),
      },
    );
    final columns = <DataTableColumn<_MarketCostImpactRow>>[
      DataTableColumn(labelKey: ProductPricingKeys.marketCostVariant, priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.sku)),
      DataTableColumn(labelKey: ProductPricingKeys.price,
        cellBuilder: (_, row) => AppText.raw(row.currentPrice)),
      DataTableColumn(labelKey: ProductPricingKeys.rulePrice,
        cellBuilder: (_, row) => AppText.raw(row.projectedPrice)),
      DataTableColumn(labelKey: ProductPricingKeys.source,
        cellBuilder: (_, row) => AppText.raw(row.status)),
    ];
    return AppFormDialog(
      titleKey: ProductPricingKeys.marketCostPreviewTitle,
      onSave: () => Navigator.of(context).pop(true),
      saveEnabled: true,
      dirty: false,
      requireDirtyToSave: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(messageKey: ProductPricingKeys.marketCostEstimated, variant: InlineBannerVariant.warning),
          AppCard(child: AppText.raw(summary)),
          AppText.raw(ProductPricingKeys.marketCostImpactRows.tr(context: context)),
          if (rows.isEmpty)
            const AppText(ProductPricingKeys.marketCostNoRows)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: context.ui.size.width(AppComponentSize.tableColumnMin) * _marketImpactColumnCount,
                child: AppDataTable<_MarketCostImpactRow>(
                  columns: columns,
                  rows: rows,
                  rowId: (row) => row.variantId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _marketImpactColumnCount = 4;

class _MarketCostForm extends StatefulWidget {
  const _MarketCostForm({required this.ids, required this.currencies});
  final List<int> ids;
  final List<ProductPricingCurrency> currencies;
  @override
  State<_MarketCostForm> createState() => _MarketCostFormState();
}

class _MarketCostFormState extends State<_MarketCostForm> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  int? _currencyId;
  ProductPricingKeys? _error;

  @override
  void initState() {
    super.initState();
    _currencyId = widget.currencies.firstWhere((currency) => currency.isBase, orElse: () => widget.currencies.first).id;
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = num.tryParse(_amount.text.trim());
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(() => _error = ProductPricingKeys.amountRequired);
      return;
    }
    if (_currencyId == null) {
      setState(() => _error = ProductPricingKeys.marketCostCurrency);
      return;
    }
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = ProductPricingKeys.reasonRequired);
      return;
    }
    Navigator.of(context).pop({
      'amount': _amount.text.trim(),
      'currency': _currencyId.toString(),
      'reason': _reason.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: ProductPricingKeys.addMarketCost,
    onSave: _save,
    saveEnabled: _amount.text.trim().isNotEmpty && _reason.text.trim().isNotEmpty,
    dirty: _amount.text.trim().isNotEmpty || _reason.text.trim().isNotEmpty,
    errorKey: _error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(ProductPricingKeys.marketCostPreview.tr(
          context: context,
          namedArgs: {'count': widget.ids.length.toString()},
        )),
        const InlineBanner(messageKey: ProductPricingKeys.marketCostDescription, variant: InlineBannerVariant.info),
        AppTextField(
          controller: _amount,
          labelKey: ProductPricingKeys.marketCostAmount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _error = null),
        ),
        const AppText(ProductPricingKeys.marketCostCurrency),
        AppChipSelect<int>(
          multiple: false,
          options: widget.currencies.map((currency) => AppChipOption<int>(value: currency.id, label: currency.code)).toList(),
          selected: _currencyId == null ? const {} : {_currencyId!},
          onChanged: (values) {
            if (values.isNotEmpty) setState(() {
              _currencyId = values.first;
              _error = null;
            });
          },
        ),
        AppTextField(
          controller: _reason,
          labelKey: ProductPricingKeys.marketCostReason,
          maxLines: 2,
          onChanged: (_) => setState(() => _error = null),
        ),
      ],
    ),
  );
}
