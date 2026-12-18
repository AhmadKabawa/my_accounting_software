import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';

void main() {
  test('parses a product-targeted rule with a complete line', () {
    final rule = PricingRule.fromJson({
      'rule': {
        'id': 3,
        'code': 'TEST-CAP-MU20',
        'name': 'Product markup',
        'notes': null,
        'status': 'active',
        'priority': 1,
        'is_forced': false,
        'is_system': false,
        'valid_from': null,
        'valid_to': null,
        'updated_at': '2026-12-13T10:00:00Z',
      },
      'lines': [
        {
          'id': 5,
          'price_list_id': 2,
          'price_list_code': 'RETAIL',
          'calculation_method': 'markup',
          'percentage': 20,
          'cost_basis': 'last_purchase',
          'rounding_increment': null,
          'is_active': true,
        },
      ],
      'targets': [
        {
          'id': 4,
          'target_type': 'product',
          'target_id': 11,
          'target_name': 'Product A',
          'is_active': true,
        },
      ],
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
        'id': 4,
        'code': 'TYPE-10',
        'name': 'Type rule',
        'status': 'draft',
        'priority': 10,
        'is_forced': false,
        'is_system': false,
      },
      'lines': [],
      'targets': [
        {
          'id': 8,
          'target_type': 'product_type',
          'target_id': 6,
          'target_name': 'Swimwear',
          'is_active': false,
        },
      ],
    });
    expect(rule.targets.single.targetType, 'product_type');
    expect(rule.targets.single.isActive, isFalse);
    expect(rule.toSaveJson()['lines'], isEmpty);
    expect(rule.toSaveJson()['targets'], hasLength(1));
  });

  test(
    'parses an empty fixed system rule and keeps both replacement arrays',
    () {
      final rule = PricingRule.fromJson({
        'rule': {
          'id': 1,
          'code': 'GENERAL',
          'name': 'General',
          'status': 'active',
          'priority': 0,
          'is_forced': true,
          'is_system': true,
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
    },
  );

  test('margin line serializes only the RPC contract fields', () {
    const line = PricingRuleLine(
      priceListId: 7,
      calculationMethod: 'margin',
      percentage: 35,
      costBasis: 'average',
      roundingIncrement: 0.05,
      isActive: true,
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

  test('list_pricing_rules rows map the actual summary contract', () {
    final rows = [
      {
        'rule_id': 9,
        'code': 'SYSTEM-GLOBAL',
        'name': 'القاعدة العامة',
        'status': 'active',
        'priority': 0,
        'is_forced': false,
        'is_system': true,
        'valid_from': null,
        'valid_to': null,
        'notes': '…',
        'lines_count': 0,
        'active_lines_count': 0,
        'price_list_ids': [],
        'targets_count': 0,
        'targets_summary': {},
        'updated_at': '2026-12-13T21:53:04+00:00',
        'total_count': 3,
      },
      {
        'rule_id': 10,
        'code': 'PRODUCT-10',
        'name': 'قاعدة المنتج',
        'status': 'active',
        'priority': 5,
        'is_forced': false,
        'is_system': false,
        'price_list_ids': [2, 4],
        'targets_count': 1,
        'targets_summary': {'product': 1},
        'total_count': 3,
      },
      {
        'rule_id': 11,
        'code': 'TYPE-11',
        'name': 'قاعدة النوع',
        'status': 'draft',
        'priority': 8,
        'is_forced': false,
        'is_system': false,
        'price_list_ids': [4],
        'targets_count': 1,
        'targets_summary': {'product_type': 1},
        'total_count': 3,
      },
    ];

    final summaries = rows.map(PricingRuleSummary.fromJson).toList();

    expect(summaries.map((row) => row.ruleId), [9, 10, 11]);
    expect(summaries.first.isSystem, isTrue);
    expect(summaries.first.totalCount, 3);
    expect(summaries[1].priceListIds, [2, 4]);
    expect(summaries[1].targetsSummary, {'product': 1});
    expect(summaries[2].targetsSummary, {'product_type': 1});
  });

  test(
    'valid_to round-trips the inclusive local end date through exclusive UTC',
    () {
      final inclusiveEnd = DateTime(2026, 12, 13);
      final saved = PricingRule(
        name: 'Date rule',
        validTo: inclusiveEnd,
      ).toSaveJson();
      final exclusiveUtc = DateTime.parse(saved['valid_to']! as String);
      expect(exclusiveUtc.toLocal(), DateTime(2026, 12, 14));

      final loaded = PricingRule.fromJson({
        'id': 12,
        'name': 'Date rule',
        'valid_to': saved['valid_to'],
        'lines': [],
        'targets': [],
      });
      expect(loaded.validTo, inclusiveEnd);
    },
  );

  test('valid_to uses local calendar-day arithmetic', () {
    final exclusiveLocalEnd = DateTime(2026, 12, 14);
    final rule = PricingRule.fromJson({
      'rule': {
        'id': 13,
        'name': 'Calendar end',
        'valid_to': exclusiveLocalEnd.toUtc().toIso8601String(),
      },
      'lines': [],
      'targets': [],
    });
    expect(rule.validTo, DateTime(2026, 12, 13));
  });
}
