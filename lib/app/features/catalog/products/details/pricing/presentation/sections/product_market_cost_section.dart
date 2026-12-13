import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

enum _MarketCostScope { all, selected, color, size }

class ProductMarketCostSection extends StatefulWidget {
  const ProductMarketCostSection({super.key, required this.state, required this.canManage});
  final ProductPricingState state;
  final bool canManage;

  @override
  State<ProductMarketCostSection> createState() => _ProductMarketCostSectionState();
}

class _ProductMarketCostSectionState extends State<ProductMarketCostSection> {
  _MarketCostScope _scope = _MarketCostScope.all;
  String? _color;
  String? _size;

  List<String> get _colors => widget.state.variants
      .map((row) => row.colorName)
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<String> get _sizes => widget.state.variants
      .map((row) => row.sizeName)
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<int> get _targetIds {
    final variants = widget.state.variants.where((row) => row.isActive);
    return switch (_scope) {
      _MarketCostScope.all => variants.map((row) => row.variantId).toList(),
      _MarketCostScope.selected => variants
          .where((row) => widget.state.selectedVariantIds.contains(row.variantId))
          .map((row) => row.variantId).toList(),
      _MarketCostScope.color => _color == null ? const [] : variants
          .where((row) => row.colorName == _color)
          .map((row) => row.variantId).toList(),
      _MarketCostScope.size => _size == null ? const [] : variants
          .where((row) => row.sizeName == _size)
          .map((row) => row.variantId).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    if (!widget.state.marketCostAvailable) {
      return const InlineBanner(messageKey: ProductPricingKeys.marketCostUnavailable, variant: InlineBannerVariant.info);
    }
    final allCurrencies = widget.state.currenciesById.values.toList();
    final baseCurrency = widget.state.baseCurrency;
    final eligibleCurrencyIds = <int>{};
    if (baseCurrency != null) {
      eligibleCurrencyIds.add(baseCurrency.id);
      final now = DateTime.now().toUtc();
      for (final rate in widget.state.approvedExchangeRates) {
        if (rate.rateDate.toUtc().isAfter(now)) continue;
        if (rate.fromCurrencyId == baseCurrency.id) eligibleCurrencyIds.add(rate.toCurrencyId);
        if (rate.toCurrencyId == baseCurrency.id) eligibleCurrencyIds.add(rate.fromCurrencyId);
      }
    }
    final currencies = allCurrencies.where((currency) => eligibleCurrencyIds.contains(currency.id)).toList()
      ..sort((a, b) => a.code.compareTo(b.code));
    final hasCurrenciesWithoutRate = allCurrencies.any((currency) => !eligibleCurrencyIds.contains(currency.id));
    final costs = {for (final item in widget.state.marketCosts) item.variantId: item};
    final rows = [
      for (final variant in widget.state.variants)
        _MarketCostTableRow(variant: variant, marketCost: costs[variant.variantId]),
    ];
    final scopeOptions = [
      AppChipOption(value: _MarketCostScope.all, label: ProductPricingKeys.marketCostScopeAll.tr(context: context)),
      AppChipOption(value: _MarketCostScope.selected, label: ProductPricingKeys.marketCostScopeSelected.tr(context: context), enabled: widget.state.selectedVariantIds.isNotEmpty),
      AppChipOption(value: _MarketCostScope.color, label: ProductPricingKeys.marketCostScopeColor.tr(context: context)),
      AppChipOption(value: _MarketCostScope.size, label: ProductPricingKeys.marketCostScopeSize.tr(context: context)),
    ];
    final columns = <DataTableColumn<_MarketCostTableRow>>[
      DataTableColumn(labelKey: ProductPricingKeys.marketCostVariant, priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw('${row.variant.colorName ?? ''} · ${row.variant.sizeName ?? ''} · ${row.variant.sku}')),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostLastPurchase, numeric: true,
        cellBuilder: (context, row) => AppText.raw(_formatCost(context, row.variant.lastPurchaseCost, baseCurrency))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostAverage, numeric: true,
        cellBuilder: (context, row) => AppText.raw(_formatCost(context, row.variant.averageCost, baseCurrency))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCost, numeric: true,
        cellBuilder: (context, row) => AppText.raw(_formatCost(context, row.marketCost?.baseCost, baseCurrency))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostDate,
        cellBuilder: (_, row) => AppDateText(value: DateTime.tryParse(row.marketCost?.createdAt ?? ''))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostHistory,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppButton(
          ProductPricingKeys.marketCostHistory,
          variant: AppButtonVariant.text,
          onPressed: () => cubit.loadVariantMarketCostHistory(row.variant.variantId),
        )),
    ];
    final historyColumns = <DataTableColumn<ProductMarketCost>>[
      DataTableColumn(labelKey: ProductPricingKeys.marketCostDate,
        cellBuilder: (_, row) => AppDateText(value: DateTime.tryParse(row.createdAt ?? ''))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostAmount, numeric: true,
        cellBuilder: (context, row) => AppText.raw(_formatCost(context, row.inputAmount, widget.state.currenciesById[row.inputCurrencyId]))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostBase, numeric: true,
        cellBuilder: (context, row) => AppText.raw(_formatCost(context, row.baseCost, baseCurrency))),
      DataTableColumn(labelKey: ProductPricingKeys.marketCostFx,
        cellBuilder: (context, row) => AppText.raw(row.exchangeRate ?? ProductPricingKeys.notAvailable.tr(context: context))),
      DataTableColumn(labelKey: ProductPricingKeys.reason,
        cellBuilder: (context, row) => AppText.raw(row.reason ?? ProductPricingKeys.notAvailable.tr(context: context))),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(ProductPricingKeys.marketCost, type: AppTextType.titleMedium),
        SizedBox(height: context.ui.spacing.xs),
        const AppText(ProductPricingKeys.marketCostDescription),
        SizedBox(height: context.ui.spacing.md),
        if (widget.canManage && hasCurrenciesWithoutRate)
          const InlineBanner(messageKey: ProductPricingKeys.marketCostNoRate, variant: InlineBannerVariant.warning),
        if (widget.canManage && currencies.isNotEmpty) ...[
          SizedBox(height: context.ui.spacing.sm),
          AppText(ProductPricingKeys.marketCostRange),
          SizedBox(height: context.ui.spacing.xs),
          AppChipSelect<_MarketCostScope>(
            options: scopeOptions,
            selected: {_scope},
            multiple: false,
            onChanged: (value) => setState(() {
              if (value.isNotEmpty) _scope = value.first;
              _color = null;
              _size = null;
            }),
          ),
          SizedBox(height: context.ui.spacing.sm),
          if (_scope == _MarketCostScope.color)
            AppChipSelect<String>(
              options: [for (final color in _colors) AppChipOption(value: color, label: color)],
              selected: _color == null ? const {} : {_color!},
              multiple: false,
              searchable: _colors.length > 8,
              onChanged: (value) => setState(() => _color = value.isEmpty ? null : value.first),
            ),
          if (_scope == _MarketCostScope.color)
            SizedBox(height: context.ui.spacing.sm),
          if (_scope == _MarketCostScope.size)
            AppChipSelect<String>(
              options: [for (final size in _sizes) AppChipOption(value: size, label: size)],
              selected: _size == null ? const {} : {_size!},
              multiple: false,
              searchable: _sizes.length > 8,
              onChanged: (value) => setState(() => _size = value.isEmpty ? null : value.first),
            ),
          SizedBox(height: context.ui.spacing.sm),
          AppButton(
            ProductPricingKeys.addMarketCost,
            onPressed: widget.state.saving || _targetIds.isEmpty
                ? null
                : () => ProductMarketCostDialog.add(context, _targetIds, currencies),
            variant: AppButtonVariant.secondary,
          ),
        ],
        if (rows.isEmpty)
          const AppText(ProductPricingKeys.noVariantsDescription)
        else ...[
          SizedBox(height: context.ui.spacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: context.ui.size.width(AppComponentSize.tableColumnPrimaryMin) +
                  context.ui.size.width(AppComponentSize.tableColumnMin) * _marketCostSecondaryColumnCount,
              child: AppDataTable<_MarketCostTableRow>(
                columns: columns,
                rows: rows,
                rowId: (row) => row.variant.variantId,
              ),
            ),
          ),
        ],
        if (widget.state.marketCostHistoryVariantId != null) ...[
          SizedBox(height: context.ui.spacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppText(ProductPricingKeys.marketCostHistory, type: AppTextType.titleSmall),
                if (widget.state.marketCostHistory.isEmpty)
                  const AppText(ProductPricingKeys.marketCostNoHistory)
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: context.ui.size.width(AppComponentSize.tableColumnPrimaryMin) +
                        context.ui.size.width(AppComponentSize.tableColumnMin) * _marketHistorySecondaryColumnCount,
                      child: AppDataTable<ProductMarketCost>(
                        columns: historyColumns,
                        rows: widget.state.marketCostHistory,
                        rowId: (row) => row.id ?? row.createdAt ?? row.variantId,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _formatCost(BuildContext context, String? amount, ProductPricingCurrency? currency) =>
      ProductPricingFormatters.formatLookupMoney(context, amount, currency);
}

class _MarketCostTableRow {
  const _MarketCostTableRow({required this.variant, required this.marketCost});
  final ProductVariantPricing variant;
  final ProductMarketCost? marketCost;
}

const _marketCostSecondaryColumnCount = 5;
const _marketHistorySecondaryColumnCount = 4;
