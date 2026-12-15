import 'pricing_rule.dart';

enum PricingRuleValidationError {
  nameRequired,
  lineRequired,
  targetRequired,
  percentageInvalid,
  dateInvalid,
}

PricingRuleValidationError? validatePricingRuleDraft(PricingRuleDraft draft) {
  if (draft.name.trim().isEmpty) return PricingRuleValidationError.nameRequired;
  if (draft.lines.isEmpty) return PricingRuleValidationError.lineRequired;
  if (draft.targets.isEmpty && !draft.isGlobalConfirmed) {
    return PricingRuleValidationError.targetRequired;
  }
  if (draft.lines.any((line) => line.percentage < 0 || line.percentage > 1000)) {
    return PricingRuleValidationError.percentageInvalid;
  }
  if (draft.validFrom != null &&
      draft.validTo != null &&
      !draft.validTo!.isAfter(draft.validFrom!)) {
    return PricingRuleValidationError.dateInvalid;
  }
  return null;
}
