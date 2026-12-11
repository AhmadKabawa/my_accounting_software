import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_calculator.dart';

void main() {
  test('markup and margin use the documented formulas', () {
    expect(PriceRuleCalculator.calculate(cost: 100, percentage: 20, method: 'markup'), 120);
    expect(PriceRuleCalculator.calculate(cost: 100, percentage: 20, method: 'margin'), closeTo(125, 0.000001));
  });

  test('rounding increment precedes decimal places and does not use a rounding mode', () {
    expect(PriceRuleCalculator.calculate(cost: 100, percentage: 12.34, method: 'markup', roundingIncrement: 0.05, decimalPlaces: 2), closeTo(112.35, 0.000001));
    expect(PriceRuleCalculator.calculate(cost: 100, percentage: 12.34, method: 'markup', decimalPlaces: 0), 112);
  });

  test('margin at 100 and negative values are rejected', () {
    expect(PriceRuleCalculator.calculate(cost: 100, percentage: 100, method: 'margin'), isNull);
    expect(PriceRuleCalculator.calculate(cost: 100, percentage: -1, method: 'markup'), isNull);
  });
}
