import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryContent extends StatelessWidget {
  const SalesUnitsSummaryContent({
    super.key,
    required this.report,
    required this.canViewPricing,
    required this.canViewCosts,
    required this.pricingAvailable,
    required this.onOpenPriceList,
    required this.onOpenMissingPrice,
    required this.onOpenNoRate,
    required this.onOpenBelowCost,
    required this.onOpenMissingBarcode,
    required this.onOpenMissingCost,
    required this.onOpenInactive,
  });

  final SalesUnitsSummaryReport report;
  final bool canViewPricing;
  final bool canViewCosts;
  final bool pricingAvailable;
  final ValueChanged<PriceListSummaryRow> onOpenPriceList;
  final ValueChanged<PriceListSummaryRow> onOpenMissingPrice;
  final ValueChanged<PriceListSummaryRow> onOpenNoRate;
  final ValueChanged<PriceListSummaryRow> onOpenBelowCost;
  final VoidCallback onOpenMissingBarcode;
  final VoidCallback onOpenMissingCost;
  final VoidCallback onOpenInactive;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;
      final columnWidth = wide
          ? (constraints.maxWidth - context.ui.spacing.md) / 2
          : constraints.maxWidth;
      final sections = [
        _attention(context),
        _prices(context),
        if (canViewCosts) _costs(context),
        _quantities(context),
        _rules(context),
        _barcodes(context),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context),
          SizedBox(height: context.ui.spacing.sm),
          Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.md,
            children: [
              for (final section in sections)
                SizedBox(width: columnWidth, child: section),
            ],
          ),
        ],
      );
    },
  );

  Widget _header(BuildContext context) {
    final parts = <String>[];
    if (report.activeVariantCount != null) {
      parts.add(SalesUnitsKeys.summaryActiveVariants.tr(
        namedArgs: {'count': report.activeVariantCount.toString()},
        context: context,
      ));
    }
    if (report.colorCount != null) {
      parts.add(SalesUnitsKeys.summaryColors.tr(
        namedArgs: {'count': report.colorCount.toString()},
        context: context,
      ));
    }
    if (report.sizeCount != null) {
      parts.add(SalesUnitsKeys.summarySizes.tr(
        namedArgs: {'count': report.sizeCount.toString()},
        context: context,
      ));
    }
    if (report.inactiveVariantsCount != null && report.inactiveVariantsCount! > 0) {
      parts.add(SalesUnitsKeys.summaryInactiveVariants.tr(
        namedArgs: {'count': report.inactiveVariantsCount.toString()},
        context: context,
      ));
    }
    if (report.unitLabels.isNotEmpty) {
      parts.add(SalesUnitsKeys.summaryUnit.tr(
        namedArgs: {'unit': report.unitLabels.join(', ')},
        context: context,
      ));
    }
    return AppCard(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(
              report.productName ?? SalesUnitsKeys.summaryUnavailable.tr(context: context),
              type: AppTextType.titleSmall,
            ),
            SizedBox(height: context.ui.spacing.xs),
            AppText.raw(
              parts.isEmpty
                  ? SalesUnitsKeys.summaryUnavailable.tr(context: context)
                  : parts.join(' · '),
              type: AppTextType.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _attention(BuildContext context) {
    final items = <Widget>[];
    void add(AppKey key, int? count, VoidCallback action) {
      if (count != null && count > 0) {
        items.add(_attentionLine(context, key, count, action));
      }
    }

    add(SalesUnitsKeys.summaryMissingBarcode, report.missingBarcodeCount, onOpenMissingBarcode);
    add(SalesUnitsKeys.summaryMissingCost, canViewCosts ? report.missingCostCount : null, onOpenMissingCost);
    add(SalesUnitsKeys.summaryInactive, report.inactiveCount, onOpenInactive);

    for (final row in report.priceListRows) {
      if (row.missingCount > 0) {
        items.add(_attentionLine(
          context,
          SalesUnitsKeys.summaryNoPrice,
          row.missingCount,
          () => onOpenMissingPrice(row),
          detail: row.priceList.name,
        ));
      }
      if (row.noRateCount > 0) {
        items.add(_attentionLine(
          context,
          SalesUnitsKeys.summaryNoRateForList,
          row.noRateCount,
          () => onOpenNoRate(row),
          detail: row.priceList.name,
        ));
      }
      if (canViewCosts && row.belowCostCount > 0) {
        items.add(_attentionLine(
          context,
          SalesUnitsKeys.summaryBelowCost,
          row.belowCostCount,
          () => onOpenBelowCost(row),
          detail: row.priceList.name,
        ));
      }
    }

    final selectedListName = report.rules?.priceListName;
    final selectedList = report.priceListRows
        .where((row) => row.priceList.name == selectedListName)
        .firstOrNull;
    if (!report.priceAlertsAvailable) {
      items.add(AppText(SalesUnitsKeys.summaryAlertsUnavailable, type: AppTextType.bodySmall));
    } else if (report.priceAlertCount != null && report.priceAlertCount! > 0 && selectedList != null) {
      items.add(_attentionLine(
        context,
        SalesUnitsKeys.summaryPriceAlerts,
        report.priceAlertCount!,
        () => onOpenPriceList(selectedList),
        detail: selectedList.priceList.name,
      ));
    }

    return _section(
      context,
      SalesUnitsKeys.summaryAttentionTitle,
      items.isEmpty
          ? AppText(SalesUnitsKeys.summaryNoIssues, type: AppTextType.bodySmall)
          : Column(children: items),
    );
  }

  Widget _attentionLine(
    BuildContext context,
    AppKey key,
    int count,
    VoidCallback action, {
    String? detail,
  }) => Padding(
    padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(key, type: AppTextType.bodyMedium),
              if (detail != null) AppText.raw(detail, type: AppTextType.bodySmall),
            ],
          ),
        ),
        AppText.raw(count.toString(), type: AppTextType.bodyMedium),
        SizedBox(width: context.ui.spacing.sm),
        AppButton(
          SalesUnitsKeys.summaryOpen,
          size: AppButtonSize.small,
          variant: AppButtonVariant.secondary,
          onPressed: action,
        ),
      ],
    ),
  );

  Widget _prices(BuildContext context) => _section(
    context,
    SalesUnitsKeys.summaryPricesTitle,
    !canViewPricing
        ? AppText(SalesUnitsKeys.summaryUnavailable)
        : !pricingAvailable
            ? AppText(SalesUnitsKeys.summaryPriceUnavailable)
            : report.priceListRows.isEmpty
                ? AppText(SalesUnitsKeys.summaryNoLists)
                : Column(
                    children: [
                      for (final row in report.priceListRows)
                        _priceListLine(context, row),
                    ],
                  ),
  );

  Widget _priceListLine(BuildContext context, PriceListSummaryRow row) {
    final lines = <Widget>[
      Row(
        children: [
          Expanded(
            child: AppText.raw(
              row.priceList.isDefault
                  ? '${row.priceList.name} · ${SalesUnitsKeys.defaultColumn.tr(context: context)}'
                  : row.priceList.name,
              type: AppTextType.titleSmall,
            ),
          ),
          if (row.manualCount > 0 && row.ruleCount > 0)
            AppText.raw('${SalesUnitsKeys.summaryManualSource.tr(context: context)} / ${SalesUnitsKeys.summaryRuleSource.tr(context: context)}', type: AppTextType.bodySmall)
          else if (row.manualCount > 0)
            AppText(SalesUnitsKeys.summaryManualSource, type: AppTextType.bodySmall)
          else if (row.ruleCount > 0)
            AppText(SalesUnitsKeys.summaryRuleSource, type: AppTextType.bodySmall),
        ],
      ),
    ];

    if (row.kind == PriceListUniformityKind.loadFailed) {
      lines.add(AppText(SalesUnitsKeys.summaryLoadFailed, type: AppTextType.bodySmall));
    } else if (row.groups.isEmpty) {
      lines.add(AppText(SalesUnitsKeys.summaryMissing, type: AppTextType.bodySmall));
    } else if (row.groups.length == 1 && row.missingCount == 0 && row.noRateCount == 0) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryAll.tr(context: context)}: ${_formatMoney(row.groups.first.money, row.priceList)}',
        type: AppTextType.bodyMedium,
      ));
    } else if (row.kind == PriceListUniformityKind.unifiedExcept) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryAll.tr(context: context)}: ${_formatMoney(row.groups.first.money, row.priceList)} · ${SalesUnitsKeys.summaryExcept.tr(context: context)}',
        type: AppTextType.bodyMedium,
      ));
      for (final group in row.groups.skip(1).take(3)) {
        lines.add(AppText.raw(
          '${group.labels.join('، ')} = ${_formatMoney(group.money, row.priceList)}',
          type: AppTextType.bodySmall,
        ));
      }
    } else {
      if (row.minimum != null && row.maximum != null) {
        lines.add(AppText.raw(
          '${_formatMoney(row.minimum!, row.priceList)} – ${_formatMoney(row.maximum!, row.priceList)}',
          type: AppTextType.bodyMedium,
        ));
      }
      for (final group in row.groups.take(3)) {
        lines.add(AppText.raw(
          '${_formatMoney(group.money, row.priceList)} · ${group.variantCount} · ${group.labels.join('، ')}',
          type: AppTextType.bodySmall,
        ));
      }
      if (row.groups.length > 3) {
        lines.add(AppText.raw(SalesUnitsKeys.summaryOtherGroups.tr(
          namedArgs: {'count': (row.groups.length - 3).toString()},
          context: context,
        )));
      }
      if (row.distinctValueCount > 1) {
        lines.add(AppText.raw(SalesUnitsKeys.summaryDifferentValues.tr(
          namedArgs: {'count': row.distinctValueCount.toString()},
          context: context,
        )));
      }
    }
    if (row.missingCount > 0) {
      lines.add(AppText.raw('${SalesUnitsKeys.summaryNoPrice.tr(context: context)}: ${row.missingCount}'));
    }
    if (row.noRateCount > 0) {
      lines.add(AppText.raw('${SalesUnitsKeys.summaryNoRateForList.tr(context: context)}: ${row.noRateCount}'));
    }
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: lines),
    );
  }

  String _formatMoney(Money money, ProductPricingPriceList list) {
    final currency = report.currenciesById[money.currencyId];
    var rounding = MoneyRoundingMethod.halfUp;
    final roundingCode = currency?.roundingMethod;
    if (roundingCode != null) {
      try {
        rounding = MoneyRoundingMethod.fromCode(roundingCode);
      } on FormatException {
        rounding = MoneyRoundingMethod.halfUp;
      }
    }
    return AmountFormatter.format(
      money,
      currency: CurrencyDisplay(
        currencyId: money.currencyId,
        decimalPlaces: currency?.decimalPlaces ?? 2,
        roundingMethod: rounding,
        label: currency?.code ??
            (money.currencyId == list.currencyId
                ? list.currencyCode
                : money.currencyId.toString()),
      ),
    );
  }

  Widget _costs(BuildContext context) {
    if (!report.costsAvailable) {
      return _section(
        context,
        SalesUnitsKeys.summaryCostTitle,
        AppText(SalesUnitsKeys.summaryCostCurrencyUnavailable, type: AppTextType.bodySmall),
      );
    }
    final list = report.priceListRows.firstOrNull?.priceList;
    if (list == null) {
      return _section(context, SalesUnitsKeys.summaryCostTitle, AppText(SalesUnitsKeys.summaryUnavailable));
    }
    return _section(
      context,
      SalesUnitsKeys.summaryCostTitle,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _moneySummaryLine(
            context,
            SalesUnitsKeys.summaryAverageCost,
            report.averageCostGroups,
            report.averageCostMissingCount,
            list,
          ),
          SizedBox(height: context.ui.spacing.xs),
          _moneySummaryLine(
            context,
            SalesUnitsKeys.summaryLastPurchase,
            report.lastPurchaseCostGroups,
            report.lastPurchaseCostMissingCount,
            list,
          ),
          SizedBox(height: context.ui.spacing.xs),
          _marginSummaryLine(context),
        ],
      ),
    );
  }

  Widget _moneySummaryLine(
    BuildContext context,
    AppKey title,
    List<SalesUnitsPriceGroup> groups,
    int missingCount,
    ProductPricingPriceList list,
  ) {
    final children = <Widget>[AppText(title, type: AppTextType.bodySmall)];
    if (groups.isEmpty) {
      children.add(missingCount > 0
          ? AppText.raw(
              '${SalesUnitsKeys.summaryMissing.tr(context: context)}: $missingCount',
              type: AppTextType.bodySmall,
            )
          : AppText(SalesUnitsKeys.summaryUnavailable, type: AppTextType.bodySmall));
    } else if (groups.length == 1 && missingCount == 0) {
      children.add(AppText.raw(
        '${SalesUnitsKeys.summaryAll.tr(context: context)}: ${_formatMoney(groups.first.money, list)}',
        type: AppTextType.bodyMedium,
      ));
    } else {
      if (groups.length > 1) {
        final sorted = [...groups]..sort((a, b) => a.money.compareTo(b.money));
        children.add(AppText.raw(
          '${_formatMoney(sorted.first.money, list)} – ${_formatMoney(sorted.last.money, list)}',
          type: AppTextType.bodyMedium,
        ));
      }
      for (final group in groups.take(3)) {
        children.add(AppText.raw(
          '${_formatMoney(group.money, list)} · ${group.variantCount} · ${group.labels.join('، ')}',
          type: AppTextType.bodySmall,
        ));
      }
      if (groups.length > 3) {
        children.add(AppText.raw(SalesUnitsKeys.summaryOtherGroups.tr(
          namedArgs: {'count': (groups.length - 3).toString()},
          context: context,
        )));
      }
      if (missingCount > 0) {
        children.add(AppText.raw(
          '${SalesUnitsKeys.summaryMissing.tr(context: context)}: $missingCount',
          type: AppTextType.bodySmall,
        ));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _marginSummaryLine(BuildContext context) {
    final minimum = report.marginMinimum;
    final maximum = report.marginMaximum;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(SalesUnitsKeys.summaryMargin, type: AppTextType.bodySmall),
        if (minimum == null || maximum == null)
          AppText(SalesUnitsKeys.summaryUnavailable, type: AppTextType.bodySmall)
        else if (minimum == maximum)
          AppText.raw('${SalesUnitsKeys.summaryAll.tr(context: context)}: ${_formatPercent(minimum)}%', type: AppTextType.bodyMedium)
        else
          AppText.raw(
            '${_formatPercent(minimum)}% – ${_formatPercent(maximum)}% · ${SalesUnitsKeys.summaryDifferentValues.tr(namedArgs: {'count': report.marginDistinctValueCount.toString()}, context: context)}',
            type: AppTextType.bodyMedium,
          ),
        if (report.marginMissingCount > 0)
          AppText.raw(
            '${SalesUnitsKeys.summaryMissing.tr(context: context)}: ${report.marginMissingCount}',
            type: AppTextType.bodySmall,
          ),
      ],
    );
  }

  String _formatPercent(Decimal value) => AmountFormatter.formatDecimal(
    value,
    decimalPlaces: 2,
    bidiIsolate: true,
  );

  Widget _quantities(BuildContext context) {
    if (!report.quantitiesAvailable) {
      return _section(context, SalesUnitsKeys.summaryQuantityTitle, AppText(SalesUnitsKeys.summaryQuantityUnavailable));
    }
    if (report.quantitySummaries.isEmpty) {
      return _section(context, SalesUnitsKeys.summaryQuantityTitle, AppText(SalesUnitsKeys.summaryNoVariants));
    }
    return _section(
      context,
      SalesUnitsKeys.summaryQuantityTitle,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in report.quantitySummaries) ...[
            if (report.quantitySummaries.length > 1)
              AppText.raw(item.unitLabel, type: AppTextType.titleSmall),
            if (item.complete)
              AppText.raw('${SalesUnitsKeys.summaryQuantityTotal.tr(context: context)}: ${_formatQuantity(item.total)}', type: AppTextType.bodyMedium)
            else
              AppText(SalesUnitsKeys.summaryQuantityUnavailable, type: AppTextType.bodySmall),
            if (item.minimum != null)
              AppText.raw('${SalesUnitsKeys.summaryQuantityMinimum.tr(context: context)}: ${item.minimumVariant ?? ''} = ${_formatQuantity(item.minimum!)}', type: AppTextType.bodySmall),
            if (item.maximum != null)
              AppText.raw('${SalesUnitsKeys.summaryQuantityMaximum.tr(context: context)}: ${_formatQuantity(item.maximum!)}', type: AppTextType.bodySmall),
            AppText.raw('${SalesUnitsKeys.summaryOutOfStock.tr(context: context)}: ${item.outOfStockCount}', type: AppTextType.bodySmall),
          ],
          if (report.quantitySummaries.length > 1)
            AppText(SalesUnitsKeys.summaryUnitQuantities, type: AppTextType.bodySmall),
        ],
      ),
    );
  }

  String _formatQuantity(Decimal value) => AmountFormatter.formatDecimal(
    value,
    decimalPlaces: 3,
    bidiIsolate: true,
  );

  Widget _rules(BuildContext context) {
    final rules = report.rules;
    if (rules == null) return _section(context, SalesUnitsKeys.summaryRulesTitle, AppText(SalesUnitsKeys.summaryUnavailable));
    if (!rules.available) return _section(context, SalesUnitsKeys.summaryRulesTitle, AppText(SalesUnitsKeys.summaryRuleUnavailable));
    final rule = rules.rule;
    return _section(
      context,
      SalesUnitsKeys.summaryRulesTitle,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(rules.priceListName, type: AppTextType.bodySmall),
          AppText.raw(rule?.ruleName ?? SalesUnitsKeys.summaryNoWinningRule.tr(context: context), type: AppTextType.bodyMedium),
          if (rule != null)
            AppText.raw('${rule.method} · ${rule.percentage}% · ${SalesUnitsKeys.summaryAppliedTo.tr(namedArgs: {'count': rules.appliedVariantCount.toString()}, context: context)}', type: AppTextType.bodySmall),
        ],
      ),
    );
  }

  Widget _barcodes(BuildContext context) {
    final total = report.barcodeTotalCount;
    final missing = report.missingBarcodeCount;
    return _section(
      context,
      SalesUnitsKeys.summaryBarcodeTitle,
      total == null || missing == null
          ? AppText(SalesUnitsKeys.summaryUnavailable)
          : AppText.raw(SalesUnitsKeys.summaryPrimaryBarcodeCount.tr(
              namedArgs: {
                'withBarcode': (total - missing).toString(),
                'total': total.toString(),
              },
              context: context,
            )),
    );
  }

  Widget _section(BuildContext context, AppKey title, Widget child) => AppCard(
    child: Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(title, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.sm),
          child,
        ],
      ),
    ),
  );
}
