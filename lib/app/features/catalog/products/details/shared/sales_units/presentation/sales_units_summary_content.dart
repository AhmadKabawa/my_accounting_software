import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_pricing_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_cost_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_rules_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_stock_sections.dart';
class SalesUnitsSummaryContent extends StatelessWidget {
  const SalesUnitsSummaryContent({
    super.key,
    required this.report,
    required this.canViewPricing,
    required this.canViewCosts,
    required this.pricingAvailable,
    required this.onOpenPriceAlerts,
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
  final ValueChanged<PriceListSummaryRow> onOpenPriceAlerts;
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
        SalesUnitsSummaryPricingSection(
          report: report,
          canViewPricing: canViewPricing,
          pricingAvailable: pricingAvailable,
        ),
        if (canViewCosts) SalesUnitsSummaryCostsSection(report: report),
        SalesUnitsSummaryQuantitySection(report: report),
        SalesUnitsSummaryRulesSection(report: report),
        SalesUnitsSummaryBarcodeSection(report: report),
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
    if (report.inactiveVariantsCount != null) {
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
    return _section(
      context,
      null,
      Column(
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
    } else if (report.priceAlertCount != null &&
        report.priceAlertCount! > 0 &&
        selectedList != null) {
      items.add(_attentionLine(
        context,
        SalesUnitsKeys.summaryPriceAlerts,
        report.priceAlertCount!,
        () => onOpenPriceAlerts(selectedList),
        detail: selectedList.priceList.name,
      ));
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
                  AppText(SalesUnitsKeys.summaryAttentionUnavailable, type: AppTextType.bodySmall),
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

  Widget _section(BuildContext context, AppKey? title, Widget child) => AppCard(
    child: Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            AppText(title, type: AppTextType.titleSmall),
            SizedBox(height: context.ui.spacing.sm),
          ],
          child,
        ],
      ),
    ),
  );
}
