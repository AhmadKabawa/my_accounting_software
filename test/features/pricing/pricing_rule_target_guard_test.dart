import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_target_guard.dart';

void main() {
  test('blocks removing the final target even when the rule is not active', () {
    expect(
      pricingRuleTargetEditBlock(
        isSystem: false,
        existingTargets: 1,
        remainingTargets: 0,
      ),
      PricingRuleTargetEditBlock.lastTarget,
    );
  });

  test('allows removing one target while another remains', () {
    expect(
      pricingRuleTargetEditBlock(
        isSystem: false,
        existingTargets: 2,
        remainingTargets: 1,
      ),
      isNull,
    );
  });

  test('blocks system rule target editing', () {
    expect(
      pricingRuleTargetEditBlock(
        isSystem: true,
        existingTargets: 1,
        remainingTargets: 1,
      ),
      PricingRuleTargetEditBlock.systemRule,
    );
  });
}
