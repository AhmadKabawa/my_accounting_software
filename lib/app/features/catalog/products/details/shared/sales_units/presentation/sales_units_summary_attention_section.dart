import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryAttentionSection extends StatelessWidget {
  const SalesUnitsSummaryAttentionSection({
    super.key,
    required this.report,
    required this.canViewCosts,
    required this.onOpenPriceAlerts,
    required this.onOpenMissingPrice,
    required this.onOpenNoRate,
    required this.onOpenBelowCost,
    required this.onOpenMissingBarcode,
    required this.onOpenMissingCost,
    required this.onOpenInactive,
  });

  final SalesUnitsSummaryReport report;
  final bool canViewCosts;
  final ValueChanged<PriceListSummaryRow> onOpenPriceAlerts;
  final ValueChanged<PriceListSummaryRow> onOpenMissingPrice;
  final ValueChanged<PriceListSummaryRow> onOpenNoRate;
  final ValueChanged<PriceListSummaryRow> onOpenBelowCost;
  final VoidCallback onOpenMissingBarcode;
  final VoidCallback onOpenMissingCost;
  final VoidCallback onOpenInactive;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    void add(AppKey key, int? count, VoidCallback action) {
      if (count != null && count > 0) {
        items.add(_attentionLine(context, key, count, action));
      }
    }

    add(
      SalesUnitsKeys.summaryMissingBarcode,
      report.missingBarcodeCount,
      onOpenMissingBarcode,
    );
    add(
      SalesUnitsKeys.summaryMissingCost,
      canViewCosts ? report.missingCostCount : null,
      onOpenMissingCost,
    );
    add(SalesUnitsKeys.summaryInactive, report.inactiveCount, onOpenInactive);

    for (final row in report.priceListRows) {
      if (row.missingCount > 0) {
        items.add(
          _attentionLine(
            context,
            SalesUnitsKeys.summaryNoPrice,
            row.missingCount,
            () => onOpenMissingPrice(row),
            detail: row.priceList.name,
          ),
        );
      }
      if (row.noRateCount > 0) {
        items.add(
          _attentionLine(
            context,
            SalesUnitsKeys.summaryNoRateForList,
            row.noRateCount,
            () => onOpenNoRate(row),
            detail: row.priceList.name,
          ),
        );
      }
      if (canViewCosts && row.belowCostCount > 0) {
        items.add(
          _attentionLine(
            context,
            SalesUnitsKeys.summaryBelowCost,
            row.belowCostCount,
            () => onOpenBelowCost(row),
            detail: row.priceList.name,
          ),
        );
      }
    }

    final selectedList = report.priceListRows
        .where((row) => row.priceList.id == report.rules?.priceListId)
        .firstOrNull;
    if (!report.priceAlertsAvailable) {
      items.add(
        AppText(
          SalesUnitsKeys.summaryAlertsUnavailable,
          type: AppTextType.bodySmall,
        ),
      );
    } else if (report.priceAlertCount != null &&
        report.priceAlertCount! > 0 &&
        selectedList != null) {
      items.add(
        _attentionLine(
          context,
          SalesUnitsKeys.summaryPriceAlerts,
          report.priceAlertCount!,
          () => onOpenPriceAlerts(selectedList),
          detail: selectedList.priceList.name,
        ),
      );
    }

    return _section(
      context,
      SalesUnitsKeys.summaryAttentionTitle,
      items.isEmpty
          ? AppText(
              report.attentionAvailable
                  ? SalesUnitsKeys.summaryNoIssues
                  : SalesUnitsKeys.summaryAttentionUnavailable,
              type: AppTextType.bodySmall,
            )
          : Column(
              children: [
                ...items,
                if (!report.attentionAvailable && report.priceAlertsAvailable)
                  AppText(
                    SalesUnitsKeys.summaryAttentionUnavailable,
                    type: AppTextType.bodySmall,
                  ),
              ],
            ),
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
              InlineBanner(
                messageKey: key,
                variant: InlineBannerVariant.warning,
              ),
              if (detail != null)
                AppText.raw(detail, type: AppTextType.bodySmall),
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
