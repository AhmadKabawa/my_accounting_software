import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_price_list_line.dart';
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
                            SalesUnitsSummaryPriceListLine(
                              row: row,
                              activeVariantCount: report.activeVariantCount,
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
