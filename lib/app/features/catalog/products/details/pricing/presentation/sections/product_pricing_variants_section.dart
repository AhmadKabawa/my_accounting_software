import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPricingVariantsSection extends StatelessWidget {
  const ProductPricingVariantsSection({
    super.key, required this.state, required this.canManage,
    required this.canViewCosts, required this.canManageCosts, required this.modelPrice,
  });
  final ProductPricingState state;
  final bool canManage, canViewCosts, canManageCosts;
  final String? modelPrice;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    final list = state.selectedPriceList!;
    final rules = {for (final rule in state.rulePrices) rule.variantId: rule};
    final rows = state.variants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(ProductPricingKeys.variants, type: AppTextType.titleMedium),
        if (canManageCosts && canViewCosts && state.baseCurrency != null)
          ProductPricingCostDialogButton(state: state, rows: rows),
        if (canManage && state.selectedVariantIds.isNotEmpty)
          BulkActionBar(
            selectedCount: state.selectedVariantIds.length,
            onClear: cubit.clearSelection,
            actions: [
              BulkAction(
                labelKey: ProductPricingKeys.setSelectedPrice,
                icon: AppIcons.edit,
                permission: const Permission('pricing.manage'),
                onRun: () => ProductPricingDialogs.editPrice(
                  context, state.selectedVariantIds.toList(), rows, list,
                  state.currencyDecimalPlaces, state.currencyRoundingMethod,
                  state.currencyRoundingIncrement, state.exchangeRate,
                  state.exchangeRateIsPriceToBase,
                ),
              ),
              BulkAction(
                labelKey: ProductPricingKeys.clearAutomatic,
                icon: AppIcons.restartAlt,
                permission: const Permission('pricing.manage'),
                onRun: () => ProductPricingDialogs.clearAutomatic(
                  context, state.selectedVariantIds.toList(), rows,
                ),
              ),
            ],
          ),
        AppDataView<ProductVariantPricing>(
          columns: _columns(context, rules, list),
          rows: rows,
          rowId: (row) => row.variantId,
          loading: state.loading,
          selectedIds: state.selectedVariantIds.map<Object>((id) => id).toSet(),
          onSelectionChanged: canManage
              ? (ids) => cubit.setSelectedVariantIds(ids.cast<int>())
              : null,
          rowActionsBuilder: canManage || canManageCosts
              ? (context, row) => _rowActions(context, row, rows)
              : null,
          cardBuilder: (context, row) => _compactCard(context, row, rules[row.variantId], list),
          emptyState: AppEmptyState(
            icon: AppIcons.products,
            titleKey: ProductPricingKeys.noVariants,
            descriptionKey: ProductPricingKeys.noVariantsDescription,
          ),
        ),
      ],
    );
  }

  List<DataTableColumn<ProductVariantPricing>> _columns(
    BuildContext context, Map<int, ProductRulePricing> rules, ProductPricingPriceList list,
  ) => [
    DataTableColumn(
      labelKey: ProductPricingKeys.variants,
      priority: DataTableColumnPriority.primary,
      cellBuilder: (context, row) => _identity(context, row),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.price,
      cellBuilder: (context, row) => _effectivePrice(context, row, list),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.rulePrice,
      cellBuilder: (context, row) => _rulePrice(context, rules[row.variantId], list),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.ruleDifference,
      cellBuilder: (context, row) => _difference(context, row, rules[row.variantId], list),
    ),
    if (canViewCosts) ...[
      DataTableColumn(
        labelKey: ProductPricingKeys.averageCost,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => _ltr(ProductPricingFormatters.formatLookupMoney(context, row.averageCost, state.baseCurrency)),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.lastPurchaseCost,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => _ltr(ProductPricingFormatters.formatLookupMoney(context, row.lastPurchaseCost, state.baseCurrency)),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.margin,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => _ltr(ProductPricingFormatters.formatMargin(row.profitMargin)),
      ),
    ],
  ];

  Widget _identity(BuildContext context, ProductVariantPricing row) => AppText.raw(
    ProductPricingKeys.variantIdentity.tr(context: context, namedArgs: {
      'color': row.colorName ?? ProductPricingKeys.notAvailable.tr(context: context),
      'size': row.sizeName ?? ProductPricingKeys.notAvailable.tr(context: context),
      'sku': row.sku,
    }),
  );

  Widget _effectivePrice(BuildContext context, ProductVariantPricing row, ProductPricingPriceList list) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppText.raw(ProductPricingFormatters.formatPrice(
          context, row.effectivePrice, list, state.currencyDecimalPlaces,
          state.currencyRoundingMethod, state.currencyRoundingIncrement,
        )),
      ),
      AppBadge(
        label: _sourceKey(row.priceSource),
        tone: row.priceSource == 'MANUAL' ? AppBadgeTone.info : AppBadgeTone.neutral,
        size: AppBadgeSize.small,
      ),
    ],
  );

  Widget _rulePrice(BuildContext context, ProductRulePricing? rule, ProductPricingPriceList list) {
    if (state.rulePricingUnavailable) return const AppText(ProductPricingKeys.ruleDataUnavailable);
    if (rule == null || rule.status == ProductRulePriceStatus.noRule) {
      return const AppText(ProductPricingKeys.rulePriceNoRule);
    }
    if (rule.status == ProductRulePriceStatus.noCost) {
      return const AppText(ProductPricingKeys.rulePriceNoCost);
    }
    if (rule.status == ProductRulePriceStatus.noRate) {
      return const AppText(ProductPricingKeys.rulePriceNoRate);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(ProductPricingFormatters.formatPrice(
            context, rule.rulePrice, list, state.currencyDecimalPlaces,
            state.currencyRoundingMethod, state.currencyRoundingIncrement,
          )),
        ),
        if (rule.ruleName != null) AppText.raw(rule.ruleName!, type: AppTextType.bodySmall),
        if (rule.rulePercentage != null) ...[
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(ProductPricingFormatters.formatRuleEquation(
              context, rule.ruleMethod, rule.rulePercentage,
            ) ?? ''),
          ),
          AppText.raw(ProductPricingKeys.ruleCostBasisValue.tr(context: context, namedArgs: {
            'basis': rule.ruleCostBasis == 'average'
                ? ProductPricingKeys.costBasisAverage.tr(context: context)
                : ProductPricingKeys.costBasisLastPurchase.tr(context: context),
          })),
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(ProductPricingKeys.baseCostValue.tr(context: context, namedArgs: {
              'amount': ProductPricingFormatters.formatLookupMoney(context, rule.baseCost, state.baseCurrency),
            })),
          ),
        ],
      ],
    );
  }

  Widget _difference(BuildContext context, ProductVariantPricing row, ProductRulePricing? rule, ProductPricingPriceList list) {
    if (row.manualPrice == null || rule?.rulePrice == null) return const AppText(ProductPricingKeys.notAvailable);
    final comparison = ProductPricingFormatters.compareManualToRule(row.manualPrice, rule!.rulePrice);
    final badge = switch (comparison) {
      RulePriceComparison.manualHigher => ProductPricingKeys.manualAbove,
      RulePriceComparison.manualLower => ProductPricingKeys.manualBelow,
      RulePriceComparison.matches => ProductPricingKeys.manualMatches,
      RulePriceComparison.unavailable => ProductPricingKeys.notAvailable,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppBadge(
          label: badge,
          tone: comparison == RulePriceComparison.matches ? AppBadgeTone.success : AppBadgeTone.warning,
          size: AppBadgeSize.small,
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(ProductPricingFormatters.formatRuleDifference(
            context, row.manualPrice, rule.rulePrice, list,
            state.currencyDecimalPlaces, state.currencyRoundingMethod,
            state.currencyRoundingIncrement,
          )),
        ),
      ],
    );
  }

  Widget _compactCard(BuildContext context, ProductVariantPricing row, ProductRulePricing? rule, ProductPricingPriceList list) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _identity(context, row),
        _effectivePrice(context, row, list),
        _rulePrice(context, rule, list),
        _difference(context, row, rule, list),
        if (canViewCosts) _costSummary(context, row),
      ],
  );

  Widget _labelledCost(BuildContext context, ProductPricingKeys label, String value) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText.raw(label.tr(context: context)),
      const SizedBox(width: 4),
      _ltr(value),
    ],
  );

  Widget _costSummary(BuildContext context, ProductVariantPricing row) => Wrap(
    spacing: 10,
    runSpacing: 4,
    children: [
      _labelledCost(context, ProductPricingKeys.averageCost, ProductPricingFormatters.formatLookupMoney(context, row.averageCost, state.baseCurrency)),
      _labelledCost(context, ProductPricingKeys.lastPurchaseCost, ProductPricingFormatters.formatLookupMoney(context, row.lastPurchaseCost, state.baseCurrency)),
      _labelledCost(context, ProductPricingKeys.margin, ProductPricingFormatters.formatMargin(row.profitMargin)),
    ],
  );

  Widget _rowActions(BuildContext context, ProductVariantPricing row, List<ProductVariantPricing> rows) => AppRowActions(
    primary: [
      if (canManage && modelPrice != null &&
          (row.effectivePrice == null || row.priceSource.toUpperCase() == 'NONE'))
        AppRowAction(
          icon: AppIcons.copy,
          labelKey: ProductPricingKeys.copyModelPrice,
          onPressed: state.saving ? null : () => ProductPricingDialogs.copyModelPrice(
            context, row, modelPrice!, state.exchangeRate, state.exchangeRateIsPriceToBase,
          ),
        ),
      if (canManage)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.enterPrice,
          onPressed: state.saving ? null : () => ProductPricingDialogs.editPrice(
            context, [row.variantId], rows, state.selectedPriceList!,
            state.currencyDecimalPlaces, state.currencyRoundingMethod,
            state.currencyRoundingIncrement, state.exchangeRate,
            state.exchangeRateIsPriceToBase,
          ),
        ),
    ],
    overflow: [
      if (canManage)
        AppRowAction(
          icon: AppIcons.restartAlt,
          labelKey: ProductPricingKeys.clearAutomatic,
          onPressed: state.saving ? null : () => ProductPricingDialogs.clearAutomatic(context, [row.variantId], rows),
        ),
      if (canManageCosts && state.baseCurrency != null)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: ProductPricingKeys.editCost,
          onPressed: state.saving ? null : () => ProductPricingCostDialog.edit(context, [row.variantId], row.variantId, state.baseCurrency!),
        ),
    ],
  );

  Widget _ltr(String value) => Directionality(
    textDirection: TextDirection.ltr,
    child: AppText.raw(value),
  );

  ProductPricingKeys _sourceKey(String value) => switch (value.toUpperCase()) {
    'MANUAL' => ProductPricingKeys.manual,
    'RULE' || 'AUTOMATIC' => ProductPricingKeys.rule,
    'NO_RATE' => ProductPricingKeys.missingRate,
    _ => ProductPricingKeys.missingPrice,
  };
}

class ProductPricingCostDialogButton extends StatelessWidget {
  const ProductPricingCostDialogButton({super.key, required this.state, required this.rows});
  final ProductPricingState state;
  final List<ProductVariantPricing> rows;

  @override
  Widget build(BuildContext context) => AppButton(
    ProductPricingKeys.editCost,
    onPressed: state.saving || state.baseCurrency == null
        ? null
        : () => ProductPricingCostDialog.edit(
            context, rows.map((row) => row.variantId).toList(), null,
            state.baseCurrency!,
          ),
    variant: AppButtonVariant.secondary,
  );
}
