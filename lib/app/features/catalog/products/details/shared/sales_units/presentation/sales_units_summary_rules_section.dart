import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

class SalesUnitsSummaryRulesSection extends StatelessWidget {
  const SalesUnitsSummaryRulesSection({super.key, required this.report});

  final SalesUnitsSummaryReport report;

  @override
  Widget build(BuildContext context) {
    final rules = report.rules;
    final child = rules == null
        ? AppText(SalesUnitsKeys.summaryUnavailable)
        : !rules.available
            ? AppText(SalesUnitsKeys.summaryRuleUnavailable)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(rules.priceListName, type: AppTextType.bodySmall),
                  AppText.raw(
                    rules.rule?.ruleName ??
                        SalesUnitsKeys.summaryNoWinningRule.tr(context: context),
                    type: AppTextType.bodyMedium,
                  ),
                  if (rules.rule != null)
                    AppText.raw(
                      '${_methodLabel(context, rules.rule!.method)} · ${rules.rule!.percentage}% · ${SalesUnitsKeys.summaryAppliedTo.tr(
                        namedArgs: {'count': rules.appliedVariantCount.toString()},
                        context: context,
                      )}',
                      type: AppTextType.bodySmall,
                    ),
                ],
              );
    return _section(context, SalesUnitsKeys.summaryRulesTitle, child);
  }

  String _methodLabel(BuildContext context, String method) =>
      switch (method.toLowerCase()) {
        'markup' => SalesUnitsKeys.summaryRuleMethodMarkup.tr(context: context),
        'margin' => SalesUnitsKeys.summaryRuleMethodMargin.tr(context: context),
        _ => method,
      };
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
