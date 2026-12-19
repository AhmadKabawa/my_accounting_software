enum PricingRuleTargetEditBlock { systemRule, lastTarget }

PricingRuleTargetEditBlock? pricingRuleTargetEditBlock({
  required bool isSystem,
  required int existingTargets,
  required int remainingTargets,
}) {
  if (isSystem) return PricingRuleTargetEditBlock.systemRule;
  if (existingTargets > 0 && remainingTargets == 0) {
    return PricingRuleTargetEditBlock.lastTarget;
  }
  return null;
}
