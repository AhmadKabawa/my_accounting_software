import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryContent extends StatelessWidget {
  const SalesUnitsSummaryContent({
    super.key,
    required this.report,
    required this.canViewPricing,
    required this.pricingAvailable,
    required this.hasUnavailableSources,
    required this.onOpenPriceList,
    required this.onOpenMissingBarcode,
    required this.onOpenMissingCost,
    required this.onOpenBelowCost,
    required this.onOpenNoRate,
    required this.onOpenInactive,
  });

  final SalesUnitsSummaryReport report;
  final bool canViewPricing;
  final bool pricingAvailable;
  final bool hasUnavailableSources;
  final ValueChanged<PriceListSummaryRow> onOpenPriceList;
  final VoidCallback onOpenMissingBarcode;
  final VoidCallback onOpenMissingCost;
  final VoidCallback onOpenBelowCost;
  final VoidCallback onOpenNoRate;
  final VoidCallback onOpenInactive;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (hasUnavailableSources) ...[
        const InlineBanner(
          messageKey: SalesUnitsKeys.summaryLoadFailed,
          variant: InlineBannerVariant.warning,
        ),
        SizedBox(height: context.ui.spacing.sm),
      ],
      if (canViewPricing) ...[
        AppText(
          SalesUnitsKeys.summaryPricesTitle,
          type: AppTextType.titleSmall,
        ),
        SizedBox(height: context.ui.spacing.sm),
        if (pricingAvailable && report.priceListRows.isEmpty)
          const AppText(SalesUnitsKeys.summaryNoLists),
        for (final row in report.priceListRows) ...[
          _priceListCard(context, row),
          SizedBox(height: context.ui.spacing.sm),
        ],
      ],
      if (report.missingBarcodeCount != null) ...[
        _metricCard(
          context,
          SalesUnitsKeys.summaryMissingBarcode,
          report.missingBarcodeCount,
          onOpenMissingBarcode,
        ),
        SizedBox(height: context.ui.spacing.sm),
      ],
      if (report.missingCostCount != null) ...[
        _metricCard(
          context,
          SalesUnitsKeys.summaryMissingCost,
          report.missingCostCount,
          onOpenMissingCost,
        ),
        SizedBox(height: context.ui.spacing.sm),
      ],
      if (report.belowCostCount != null) ...[
        _metricCard(
          context,
          SalesUnitsKeys.summaryBelowCost,
          report.belowCostCount,
          onOpenBelowCost,
        ),
        SizedBox(height: context.ui.spacing.sm),
      ],
      if (report.noRateCount != null) ...[
        _metricCard(
          context,
          SalesUnitsKeys.summaryNoRate,
          report.noRateCount,
          onOpenNoRate,
        ),
        SizedBox(height: context.ui.spacing.sm),
      ],
      if (report.inactiveVariantsCount != null) ...[
        _metricCard(
          context,
          SalesUnitsKeys.summaryInactive,
          report.inactiveVariantsCount,
          onOpenInactive,
        ),
        SizedBox(height: context.ui.spacing.sm),
      ],
    ],
  );

  Widget _priceListCard(BuildContext context, PriceListSummaryRow row) {
    final label = switch (row.kind) {
      PriceListUniformityKind.unified => SalesUnitsKeys.summaryUnified,
      PriceListUniformityKind.unifiedExcept =>
        SalesUnitsKeys.summaryUnifiedExcept,
      PriceListUniformityKind.varied => SalesUnitsKeys.summaryVaried,
      PriceListUniformityKind.missing => SalesUnitsKeys.summaryMissing,
      PriceListUniformityKind.noRate => SalesUnitsKeys.summaryNoRate,
      PriceListUniformityKind.loadFailed => SalesUnitsKeys.summaryLoadFailed,
    };
    return AppCard(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(
                    row.priceList.name,
                    type: AppTextType.titleSmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(label, type: AppTextType.bodySmall),
                  if (row.exceptionLabels.isNotEmpty) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    AppText.raw(row.exceptionLabels.join(', ')),
                  ],
                  if (row.missingCount > 0) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    AppText.raw(row.missingCount.toString()),
                  ],
                ],
              ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            AppButton(
              SalesUnitsKeys.summaryOpen,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: () => onOpenPriceList(row),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    AppKey title,
    int? count,
    VoidCallback onOpen,
  ) => AppCard(
    child: Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: Row(
        children: [
          Expanded(child: AppText(title, type: AppTextType.titleSmall)),
          if (count == null)
            AppText(
              SalesUnitsKeys.summaryUnavailable,
              type: AppTextType.bodyMedium,
            )
          else
            AppText.raw(count.toString(), type: AppTextType.bodyMedium),
          SizedBox(width: context.ui.spacing.sm),
          AppButton(
            SalesUnitsKeys.summaryOpen,
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            onPressed: onOpen,
          ),
        ],
      ),
    ),
  );
}
