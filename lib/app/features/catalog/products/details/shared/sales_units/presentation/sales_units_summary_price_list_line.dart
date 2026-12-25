import 'package:flutter/material.dart';
import 'sales_units_summary_money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryPriceListLine extends StatefulWidget {
  const SalesUnitsSummaryPriceListLine({
    super.key,
    required this.row,
    required this.activeVariantCount,
    required this.moneyText,
  });

  final PriceListSummaryRow row;
  final int? activeVariantCount;
  final Widget Function(Money, ProductPricingPriceList) moneyText;

  @override
  State<SalesUnitsSummaryPriceListLine> createState() =>
      _SalesUnitsSummaryPriceListLineState();
}

class _SalesUnitsSummaryPriceListLineState
    extends State<SalesUnitsSummaryPriceListLine> {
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
            AppText(
              SalesUnitsKeys.summaryManualSource,
              type: AppTextType.bodySmall,
            )
          else if (row.ruleCount > 0)
            AppText(
              SalesUnitsKeys.summaryRuleSource,
              type: AppTextType.bodySmall,
            ),
        ],
      ),
    ];

    if (row.kind == PriceListUniformityKind.loadFailed) {
      lines.add(
        AppText(SalesUnitsKeys.summaryLoadFailed, type: AppTextType.bodySmall),
      );
    } else if (row.groups.isEmpty) {
      lines.add(
        AppText(
          row.missingCount > 0
              ? SalesUnitsKeys.summaryMissing
              : row.noRateCount > 0
              ? SalesUnitsKeys.summaryNoRateForList
              : widget.activeVariantCount == 0
              ? SalesUnitsKeys.summaryNoVariants
              : SalesUnitsKeys.summaryUnavailable,
          type: AppTextType.bodySmall,
        ),
      );
    } else if (row.groups.length == 1 &&
        row.missingCount == 0 &&
        row.noRateCount == 0) {
      lines.add(
        salesUnitsSummaryMoneyLine(context, [
          const AppText(SalesUnitsKeys.summaryAll),
          widget.moneyText(row.groups.first.money, row.priceList),
        ]),
      );
    } else if (row.groups.length == 1) {
      lines.add(_groupLine(context, row.groups.first));
    } else if (row.kind == PriceListUniformityKind.unifiedExcept) {
      lines.add(
        salesUnitsSummaryMoneyLine(context, [
          const AppText(SalesUnitsKeys.summaryAll),
          widget.moneyText(row.groups.first.money, row.priceList),
          const AppText(SalesUnitsKeys.summaryExcept),
        ]),
      );
      final exceptions = row.groups.skip(1).toList(growable: false);
      final visible = _expanded ? exceptions : exceptions.take(3).toList();
      for (final group in visible) {
        lines.add(_groupLine(context, group));
      }
      if (exceptions.length > 3) {
        lines.add(
          _showMore(
            context,
            _expanded ? 0 : exceptions.length - visible.length,
          ),
        );
      }
    } else {
      if (row.currencyCount > 1) {
        lines.add(
          AppText(
            SalesUnitsKeys.summaryDifferentCurrencies,
            type: AppTextType.bodySmall,
          ),
        );
      }
      if (row.minimum != null && row.maximum != null) {
        lines.add(
          salesUnitsSummaryMoneyLine(context, [
            widget.moneyText(row.minimum!, row.priceList),
            const AppText.raw('–'),
            widget.moneyText(row.maximum!, row.priceList),
          ]),
        );
      }
      final visible = _expanded ? row.groups : row.groups.take(3).toList();
      for (final group in visible) {
        lines.add(_groupLine(context, group));
      }
      if (row.groups.length > 3) {
        lines.add(
          _showMore(
            context,
            _expanded ? 0 : row.groups.length - visible.length,
          ),
        );
      }
      if (row.distinctValueCount > 1) {
        lines.add(
          AppText.raw(
            SalesUnitsKeys.summaryDifferentValues.tr(
              namedArgs: {'count': row.distinctValueCount.toString()},
              context: context,
            ),
          ),
        );
      }
    }

    if (row.missingCount > 0) {
      lines.add(
        AppText.raw(
          '${SalesUnitsKeys.summaryNoPrice.tr(context: context)}: ${row.missingCount}',
          type: AppTextType.bodySmall,
        ),
      );
    }
    if (row.noRateCount > 0) {
      lines.add(
        AppText.raw(
          '${SalesUnitsKeys.summaryNoRateForList.tr(context: context)}: ${row.noRateCount}',
          type: AppTextType.bodySmall,
        ),
      );
    }
    if (row.belowCostCount > 0) {
      lines.add(
        AppText.raw(
          '${SalesUnitsKeys.summaryBelowCost.tr(context: context)}: ${row.belowCostCount}',
          type: AppTextType.bodySmall,
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: lines,
      ),
    );
  }

  Widget _groupLine(BuildContext context, SalesUnitsPriceGroup group) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      salesUnitsSummaryMoneyLine(context, [
        widget.moneyText(group.money, widget.row.priceList),
        AppText.raw(
          '${group.variantCount} · ${group.labels.join('، ')}',
          type: AppTextType.bodySmall,
        ),
      ]),
      if (group.moreCount > 0)
        AppText.raw(
          SalesUnitsKeys.summaryOtherGroups.tr(
            namedArgs: {'count': group.moreCount.toString()},
            context: context,
          ),
          type: AppTextType.bodySmall,
        ),
    ],
  );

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
}
