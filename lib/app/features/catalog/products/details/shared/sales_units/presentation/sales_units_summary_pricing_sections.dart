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
class SalesUnitsSummaryPricingSection extends StatelessWidget {
  const SalesUnitsSummaryPricingSection({
    super.key,
    required this.report,
    required this.canViewPricing,
    required this.pricingAvailable,
  });

  final SalesUnitsSummaryReport report;
  final bool canViewPricing;
  final bool pricingAvailable;

  @override
  Widget build(BuildContext context) => _section(
    context,
    SalesUnitsKeys.summaryPricesTitle,
    !canViewPricing
        ? AppText(SalesUnitsKeys.summaryUnavailable)
        : !pricingAvailable
            ? AppText(SalesUnitsKeys.summaryPriceUnavailable)
            : report.priceListRows.isEmpty
                ? AppText(SalesUnitsKeys.summaryNoLists)
                : report.allPriceListsSame && report.sharedPrice != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText.raw(
                            '${SalesUnitsKeys.summaryAllPriceLists.tr(context: context)}: ${_formatMoney(report, report.sharedPrice!, report.priceListRows.first.priceList)}',
                            type: AppTextType.bodyMedium,
                          ),
                          for (final row in report.priceListRows)
                            AppText.raw(
                              '${row.priceList.name} · ${_sourceLabel(context, row)}',
                              type: AppTextType.bodySmall,
                            ),
                        ],
                      )
                    : Column(
                        children: [
                          for (final row in report.priceListRows)
                            _SalesUnitsPriceListLine(
                              row: row,
                              formatMoney: (money, list) => _formatMoney(report, money, list),
                            ),
                        ],
                      ),
  );

  static String _sourceLabel(BuildContext context, PriceListSummaryRow row) {
    if (row.manualCount > 0 && row.ruleCount > 0) {
      return '${SalesUnitsKeys.summaryManualSource.tr(context: context)} / ${SalesUnitsKeys.summaryRuleSource.tr(context: context)}';
    }
    if (row.manualCount > 0) return SalesUnitsKeys.summaryManualSource.tr(context: context);
    if (row.ruleCount > 0) return SalesUnitsKeys.summaryRuleSource.tr(context: context);
    return SalesUnitsKeys.summaryUnavailable.tr(context: context);
  }

  static String _formatMoney(
    SalesUnitsSummaryReport report,
    Money money,
    ProductPricingPriceList list,
  ) {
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
}

class _SalesUnitsPriceListLine extends StatefulWidget {
  const _SalesUnitsPriceListLine({
    required this.row,
    required this.activeVariantCount,
    required this.formatMoney,
  });

  final PriceListSummaryRow row;
  final int? activeVariantCount;
  final String Function(Money, ProductPricingPriceList) formatMoney;

  @override
  State<_SalesUnitsPriceListLine> createState() =>
      _SalesUnitsPriceListLineState();
}

class _SalesUnitsPriceListLineState extends State<_SalesUnitsPriceListLine> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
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
            AppText.raw(
              '${SalesUnitsKeys.summaryManualSource.tr(context: context)} / ${SalesUnitsKeys.summaryRuleSource.tr(context: context)}',
              type: AppTextType.bodySmall,
            )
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
      lines.add(AppText(
        row.missingCount > 0 || row.noRateCount > 0
            ? SalesUnitsKeys.summaryMissing
            : widget.activeVariantCount == 0
                ? SalesUnitsKeys.summaryNoVariants
                : SalesUnitsKeys.summaryUnavailable,
        type: AppTextType.bodySmall,
      ));
    } else if (row.groups.length == 1) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryAll.tr(context: context)}: ${widget.formatMoney(row.groups.first.money, row.priceList)}',
        type: AppTextType.bodyMedium,
      ));
    } else if (row.kind == PriceListUniformityKind.unifiedExcept) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryAll.tr(context: context)}: ${widget.formatMoney(row.groups.first.money, row.priceList)} · ${SalesUnitsKeys.summaryExcept.tr(context: context)}',
        type: AppTextType.bodyMedium,
      ));
      final exceptions = row.groups.skip(1).toList(growable: false);
      final visible = _expanded ? exceptions : exceptions.take(3).toList();
      for (final group in visible) {
        lines.add(_groupLine(context, group));
      }
      if (exceptions.length > visible.length) {
        lines.add(_showMore(context, exceptions.length - visible.length));
      }
    } else {
      if (row.minimum != null && row.maximum != null) {
        lines.add(AppText.raw(
          '${widget.formatMoney(row.minimum!, row.priceList)} – ${widget.formatMoney(row.maximum!, row.priceList)}',
          type: AppTextType.bodyMedium,
        ));
      }
      final visible = _expanded ? row.groups : row.groups.take(3).toList();
      for (final group in visible) {
        lines.add(_groupLine(context, group));
      }
      if (row.groups.length > visible.length) {
        lines.add(_showMore(context, row.groups.length - visible.length));
      }
      if (row.distinctValueCount > 1) {
        lines.add(AppText.raw(SalesUnitsKeys.summaryDifferentValues.tr(
          namedArgs: {'count': row.distinctValueCount.toString()},
          context: context,
        )));
      }
    }

    if (row.missingCount > 0) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryNoPrice.tr(context: context)}: ${row.missingCount}',
        type: AppTextType.bodySmall,
      ));
    }
    if (row.noRateCount > 0) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryNoRateForList.tr(context: context)}: ${row.noRateCount}',
        type: AppTextType.bodySmall,
      ));
    }
    if (row.belowCostCount > 0) {
      lines.add(AppText.raw(
        '${SalesUnitsKeys.summaryBelowCost.tr(context: context)}: ${row.belowCostCount}',
        type: AppTextType.bodySmall,
      ));
    }

    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: lines,
      ),
    );
  }

  Widget _groupLine(BuildContext context, SalesUnitsPriceGroup group) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(
            '${widget.formatMoney(group.money, widget.row.priceList)} · ${group.variantCount} · ${group.labels.join('، ')}',
            type: AppTextType.bodySmall,
          ),
          if (group.moreCount > 0)
            AppText.raw(SalesUnitsKeys.summaryOtherGroups.tr(
              namedArgs: {'count': group.moreCount.toString()},
              context: context,
            ), type: AppTextType.bodySmall),
        ],
      );

  Widget _showMore(BuildContext context, int count) => Row(
    children: [
      Expanded(
        child: AppText.raw(SalesUnitsKeys.summaryOtherGroups.tr(
          namedArgs: {'count': count.toString()},
          context: context,
        ), type: AppTextType.bodySmall),
      ),
      AppButton(
        SalesUnitsKeys.summaryOpen,
        size: AppButtonSize.small,
        variant: AppButtonVariant.secondary,
        onPressed: () => setState(() => _expanded = !_expanded),
      ),
    ],
  );
}

