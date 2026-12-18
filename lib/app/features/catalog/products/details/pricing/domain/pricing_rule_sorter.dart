import 'pricing_rule.dart';

int comparePricingRules(PricingRule a, PricingRule b) {
  if (a.isForced != b.isForced) return a.isForced ? -1 : 1;
  final specificity = _specificity(b).compareTo(_specificity(a));
  if (specificity != 0) return specificity;
  final priority = a.priority.compareTo(b.priority);
  return priority != 0 ? priority : a.id.compareTo(b.id);
}

int _specificity(PricingRule rule) {
  if (rule.targets.any((target) => target.targetType == 'product')) return 5;
  if (rule.targets.any((target) => target.targetType == 'product_type'))
    return 4;
  if (rule.targets.any(
    (target) => target.targetType == 'category' || target.targetType == 'brand',
  ))
    return 3;
  if (rule.targets.any((target) => target.targetType == 'tag')) return 2;
  return 0;
}
