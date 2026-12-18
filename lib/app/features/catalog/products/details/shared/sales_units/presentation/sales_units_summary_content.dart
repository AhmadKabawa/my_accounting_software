import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_attention_section.dart';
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
        SalesUnitsSummaryAttentionSection(
          report: report,
          canViewCosts: canViewCosts,
          onOpenPriceAlerts: onOpenPriceAlerts,
          onOpenMissingPrice: onOpenMissingPrice,
          onOpenNoRate: onOpenNoRate,
          onOpenBelowCost: onOpenBelowCost,
          onOpenMissingBarcode: onOpenMissingBarcode,
          onOpenMissingCost: onOpenMissingCost,
          onOpenInactive: onOpenInactive,
        ),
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
      parts.add(
        SalesUnitsKeys.summaryActiveVariants.tr(
          namedArgs: {'count': report.activeVariantCount.toString()},
          context: context,
        ),
      );
    }
    if (report.unpersistedActiveVariantCount != null &&
        report.unpersistedActiveVariantCount! > 0) {
      parts.add(
        SalesUnitsKeys.summaryUnsavedVariants.tr(
          namedArgs: {'count': report.unpersistedActiveVariantCount.toString()},
          context: context,
        ),
      );
    }
    if (report.colorCount != null) {
      parts.add(
        SalesUnitsKeys.summaryColorCount.tr(
          namedArgs: {'count': report.colorCount.toString()},
          context: context,
        ),
      );
    }
    if (report.sizeCount != null) {
      parts.add(
        SalesUnitsKeys.summarySizes.tr(
          namedArgs: {'count': report.sizeCount.toString()},
          context: context,
        ),
      );
    }
    if (report.inactiveVariantsCount != null) {
      parts.add(
        SalesUnitsKeys.summaryInactiveVariants.tr(
          namedArgs: {'count': report.inactiveVariantsCount.toString()},
          context: context,
        ),
      );
    }
    if (report.activeVariantCount != null && report.activeVariantCount! > 0) {
      parts.add(
        report.unitLabels.isEmpty
            ? SalesUnitsKeys.summaryUnitUnavailable.tr(context: context)
            : SalesUnitsKeys.summaryUnit.tr(
                namedArgs: {'unit': report.unitLabels.join(', ')},
                context: context,
              ),
      );
    }
    return AppCard(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(
              report.productName?.trim().isNotEmpty == true
                  ? report.productName!.trim()
                  : SalesUnitsKeys.summaryUnavailable.tr(context: context),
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
}
