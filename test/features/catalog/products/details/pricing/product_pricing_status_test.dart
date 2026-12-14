import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';

void main() {
  test('preserves all documented rule pricing states and unknown values', () {
    ProductRulePricingModel row(String status) => ProductRulePricingModel({
      'variant_id': 7,
      'rule_status': status,
    });
    expect(row('OK').toEntity().status.name, 'ok');
    expect(row('NO_RULE').toEntity().status.name, 'noRule');
    expect(row('NO_COST').toEntity().status.name, 'noCost');
    expect(row('NO_RATE').toEntity().status.name, 'noRate');
    expect(row('FUTURE_STATUS').toEntity().status.name, 'unknown');
  });

  test('maps system-rule metadata for guarded target editing', () {
    final assignment = ProductRuleAssignmentModel({
      'rule_id': 9,
      'has_direct_target': true,
      'is_system': true,
      'matched_via': const [],
    }).toEntity();
    expect(assignment.isSystem, isTrue);
  });
}
