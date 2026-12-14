import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';

void main() {
  test('parses a product-targeted rule with a complete line', () {
    final rule = PricingRule.fromJson({
      'rule': {
        'id': 3, 'code': 'TEST-CAP-MU20', 'name': 'Product markup',
        'notes': null, 'status': 'active', 'priority': 1, 'is_forced': false,
        'is_system': false, 'valid_from': null, 'valid_to': null,
        'updated_at': '2026-12-13T10:00:00Z',
      },
      'lines': [{
        'id': 5, 'price_list_id': 2, 'price_list_code': 'RETAIL',
        'calculation_method': 'markup', 'percentage': 20,
        'cost_basis': 'last_purchase', 'rounding_increment': null, 'is_active': true,
      }],
      'targets': [{
        'id': 4, 'target_type': 'product', 'target_id': 11,
        'target_name': 'Product A', 'is_active': true,
      }],
    });
    expect(rule.id, 3);
    expect(rule.lines.single.percentage, 20);
    expect(rule.targets.single.targetType, 'product');
    expect(rule.toSaveJson()['lines'], hasLength(1));
    expect(rule.toSaveJson()['targets'], hasLength(1));
  });

  test('parses product-type targets and preserves inactive state', () {
    final rule = PricingRule.fromJson({
      'rule': {
        'id': 4, 'code': 'TYPE-10', 'name': 'Type rule', 'status': 'draft',
        'priority': 10, 'is_forced': false, 'is_system': false,
      },
      'lines': [],
      'targets': [{
        'id': 8, 'target_type': 'product_type', 'target_id': 6,
        'target_name': 'Swimwear', 'is_active': false,
      }],
    });
    expect(rule.targets.single.targetType, 'product_type');
    expect(rule.targets.single.isActive, isFalse);
    expect(rule.toSaveJson()['lines'], isEmpty);
    expect(rule.toSaveJson()['targets'], hasLength(1));
  });

  test('parses an empty fixed system rule and keeps both replacement arrays', () {
    final rule = PricingRule.fromJson({
      'rule': {
        'id': 1, 'code': 'GENERAL', 'name': 'General', 'status': 'active',
        'priority': 0, 'is_forced': true, 'is_system': true,
        'notes': 'System notes',
      },
      'lines': [],
      'targets': [],
    });
    expect(rule.isSystem, isTrue);
    expect(rule.lines, isEmpty);
    expect(rule.targets, isEmpty);
    expect(rule.toSaveJson().containsKey('lines'), isTrue);
    expect(rule.toSaveJson().containsKey('targets'), isTrue);
  });

  test('margin line serializes only the RPC contract fields', () {
    const line = PricingRuleLine(
      priceListId: 7, calculationMethod: 'margin', percentage: 35,
      costBasis: 'average', roundingIncrement: 0.05, isActive: true,
    );
    expect(line.toSaveJson(), {
      'price_list_id': 7,
      'calculation_method': 'margin',
      'percentage': 35,
      'cost_basis': 'average',
      'rounding_increment': 0.05,
      'is_active': true,
    });
  });
}
