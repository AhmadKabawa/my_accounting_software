import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';

bool pricingRuleAppliesToProduct(
  PricingRule rule,
  int productId,
  Set<int> backendApplicableRuleIds,
) =>
    backendApplicableRuleIds.contains(rule.id) ||
    rule.targets.isEmpty ||
    rule.targets.any(
      (target) =>
          target.targetType == 'product' && target.targetId == productId,
    );

String pricingRuleTargetSummary(BuildContext context, PricingRule rule) {
  if (rule.targets.isEmpty)
    return PricingRulesKeys.general.tr(context: context);
  final counts = <String, int>{};
  for (final target in rule.targets) {
    counts.update(target.targetType, (value) => value + 1, ifAbsent: () => 1);
  }
  return counts.entries
      .map((entry) {
        final label = switch (entry.key) {
          'product' => PricingRulesKeys.productTarget.tr(context: context),
          'product_type' => PricingRulesKeys.productTypeTarget.tr(
            context: context,
          ),
          'category' => PricingRulesKeys.categoryTarget.tr(context: context),
          'brand' => PricingRulesKeys.brandTarget.tr(context: context),
          'tag' => PricingRulesKeys.tagTarget.tr(context: context),
          _ => entry.key,
        };
        return '${entry.value} $label';
      })
      .join('، ');
}
