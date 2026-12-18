import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryQuantitySection extends StatelessWidget {
  const SalesUnitsSummaryQuantitySection({super.key, required this.report});

  final SalesUnitsSummaryReport report;

  @override
  Widget build(BuildContext context) {
    if (!report.quantitiesAvailable) {
      return _section(
        context,
        SalesUnitsKeys.summaryQuantityTitle,
        AppText(SalesUnitsKeys.summaryQuantityUnavailable),
      );
    }
    if (report.quantitySummaries.isEmpty) {
      return _section(
        context,
        SalesUnitsKeys.summaryQuantityTitle,
        AppText(SalesUnitsKeys.summaryNoVariants),
      );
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
              AppText.raw(
                '${SalesUnitsKeys.summaryQuantityTotal.tr(context: context)}: ${_formatQuantity(item.total)}',
                type: AppTextType.bodyMedium,
              )
            else
              AppText(
                SalesUnitsKeys.summaryQuantityUnavailable,
                type: AppTextType.bodySmall,
              ),
            if (item.minimum != null)
              AppText.raw(
                '${SalesUnitsKeys.summaryQuantityMinimum.tr(context: context)}: ${item.minimumVariant ?? ''} = ${_formatQuantity(item.minimum!)}',
                type: AppTextType.bodySmall,
              ),
            if (item.maximum != null)
              AppText.raw(
                '${SalesUnitsKeys.summaryQuantityMaximum.tr(context: context)}: ${_formatQuantity(item.maximum!)}',
                type: AppTextType.bodySmall,
              ),
            if (item.complete)
              AppText.raw(
                '${SalesUnitsKeys.summaryOutOfStock.tr(context: context)}: ${item.outOfStockCount}',
                type: AppTextType.bodySmall,
              ),
          ],
          if (report.quantitySummaries.length > 1)
            AppText(
              SalesUnitsKeys.summaryUnitQuantities,
              type: AppTextType.bodySmall,
            ),
        ],
      ),
    );
  }

  String _formatQuantity(Decimal value) =>
      AmountFormatter.formatDecimal(value, decimalPlaces: 3, bidiIsolate: true);
}

class SalesUnitsSummaryBarcodeSection extends StatelessWidget {
  const SalesUnitsSummaryBarcodeSection({super.key, required this.report});

  final SalesUnitsSummaryReport report;

  @override
  Widget build(BuildContext context) {
    final total = report.barcodeTotalCount;
    final missing = report.missingBarcodeCount;
    return _section(
      context,
      SalesUnitsKeys.summaryBarcodeTitle,
      total == null || missing == null
          ? AppText(SalesUnitsKeys.summaryUnavailable)
          : total == 0
          ? AppText(SalesUnitsKeys.summaryNoVariants)
          : AppText.raw(
              SalesUnitsKeys.summaryPrimaryBarcodeCount.tr(
                namedArgs: {
                  'withBarcode': (total - missing).toString(),
                  'total': total.toString(),
                },
                context: context,
              ),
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
