import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'sales_units_summary_money.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryCostsSection extends StatefulWidget {
  const SalesUnitsSummaryCostsSection({super.key, required this.report});

  final SalesUnitsSummaryReport report;

  @override
  State<SalesUnitsSummaryCostsSection> createState() =>
      _SalesUnitsSummaryCostsSectionState();
}

class _SalesUnitsSummaryCostsSectionState
    extends State<SalesUnitsSummaryCostsSection> {
  bool _expanded = false;

  SalesUnitsSummaryReport get report => widget.report;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    if (report.activeVariantCount == 0) {
      return _section(
        context,
        SalesUnitsKeys.summaryCostTitle,
        AppText(SalesUnitsKeys.summaryNoVariants),
      );
    }
    if (!report.costsAvailable) {
      return _section(
        context,
        SalesUnitsKeys.summaryCostTitle,
        AppText(
          SalesUnitsKeys.summaryCostCurrencyUnavailable,
          type: AppTextType.bodySmall,
        ),
      );
    }
    final list = report.priceListRows.firstOrNull?.priceList;
    if (list == null) {
      return _section(
        context,
        SalesUnitsKeys.summaryCostTitle,
        AppText(SalesUnitsKeys.summaryUnavailable),
      );
    }
    return AppMoneyDisplayBatch(
      kind: AppMoneyBatchKind.book,
      amounts: [
        for (final group in report.averageCostGroups) group.money,
        for (final group in report.lastPurchaseCostGroups) group.money,
      ],
      child: _section(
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
      children.add(
        missingCount > 0
            ? AppText.raw(
                '${SalesUnitsKeys.summaryMissing.tr(context: context)}: $missingCount',
                type: AppTextType.bodySmall,
              )
            : AppText(
                SalesUnitsKeys.summaryUnavailable,
                type: AppTextType.bodySmall,
              ),
      );
    } else if (groups.length == 1 && missingCount == 0) {
      children.add(
        salesUnitsSummaryMoneyLine(context, [
          const AppText(SalesUnitsKeys.summaryAll),
          salesUnitsSummaryMoney(report, groups.first.money, list),
        ]),
      );
    } else {
      if (groups.length > 1) {
        final sorted = [...groups]..sort((a, b) => a.money.compareTo(b.money));
        children.add(
          salesUnitsSummaryMoneyLine(context, [
            salesUnitsSummaryMoney(report, sorted.first.money, list),
            const AppText.raw('–'),
            salesUnitsSummaryMoney(report, sorted.last.money, list),
          ]),
        );
      }
      for (final group in groups.take(_expanded ? groups.length : 3)) {
        children.add(
          salesUnitsSummaryMoneyLine(context, [
            salesUnitsSummaryMoney(report, group.money, list),
            AppText.raw(
              '${group.variantCount} · ${group.labels.join('، ')}',
              type: AppTextType.bodySmall,
            ),
          ]),
        );
        if (group.moreCount > 0) {
          children.add(
            AppText.raw(
              SalesUnitsKeys.summaryOtherGroups.tr(
                namedArgs: {'count': group.moreCount.toString()},
                context: context,
              ),
              type: AppTextType.bodySmall,
            ),
          );
        }
      }
      if (groups.length > 3) {
        children.add(_showMore(context, _expanded ? 0 : groups.length - 3));
      }
      if (missingCount > 0) {
        children.add(
          AppText.raw(
            '${SalesUnitsKeys.summaryMissing.tr(context: context)}: $missingCount',
            type: AppTextType.bodySmall,
          ),
        );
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
        AppText.raw(
          report.marginPriceListName == null
              ? SalesUnitsKeys.summaryMargin.tr(context: context)
              : '${SalesUnitsKeys.summaryMargin.tr(context: context)} · ${report.marginPriceListName}',
          type: AppTextType.bodySmall,
        ),
        if (!report.marginAvailable)
          AppText(
            SalesUnitsKeys.summaryUnavailable,
            type: AppTextType.bodySmall,
          )
        else if (minimum == null || maximum == null)
          AppText(
            SalesUnitsKeys.summaryUnavailable,
            type: AppTextType.bodySmall,
          )
        else if (minimum == maximum && report.marginMissingCount == 0)
          AppText.raw(
            '${SalesUnitsKeys.summaryAll.tr(context: context)}: ${_formatPercent(minimum)}%',
            type: AppTextType.bodyMedium,
          )
        else
          AppText.raw(
            '${_formatPercent(minimum)}% – ${_formatPercent(maximum)}% · ${SalesUnitsKeys.summaryDifferentValues.tr(namedArgs: {'count': report.marginDistinctValueCount.toString()}, context: context)}',
            type: AppTextType.bodyMedium,
          ),
        if (report.marginAvailable &&
            minimum != null &&
            maximum != null &&
            (minimum != maximum || report.marginMissingCount > 0)) ...[
          for (final group in report.marginGroups.take(
            _expanded ? report.marginGroups.length : 3,
          ))
            AppText.raw(
              '${_formatPercent(group.value)}% · ${group.variantCount} · ${group.labels.join('، ')}',
              type: AppTextType.bodySmall,
            ),
          if (report.marginGroups.length > 3)
            _showMore(context, _expanded ? 0 : report.marginGroups.length - 3),
        ],
        if (report.marginAvailable && report.marginMissingCount > 0)
          AppText.raw(
            '${SalesUnitsKeys.summaryMissing.tr(context: context)}: ${report.marginMissingCount}',
            type: AppTextType.bodySmall,
          ),
      ],
    );
  }

  Widget _showMore(BuildContext context, int count) => Row(
    children: [
      if (!_expanded)
        Expanded(
          child: AppText.raw(
            SalesUnitsKeys.summaryOtherGroups.tr(
              namedArgs: {'count': count.toString()},
              context: context,
            ),
            type: AppTextType.bodySmall,
          ),
        ),
      AppButton(
        _expanded
            ? SalesUnitsKeys.summaryShowLess
            : SalesUnitsKeys.summaryShowMore,
        size: AppButtonSize.small,
        variant: AppButtonVariant.secondary,
        onPressed: () => setState(() => _expanded = !_expanded),
      ),
    ],
  );

  String _formatPercent(Decimal value) =>
      AmountFormatter.formatDecimal(value, decimalPlaces: 2, bidiIsolate: true);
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
