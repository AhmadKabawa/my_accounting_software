import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';

void main() {
  test('audit entry parses base and entered currency without double', () {
    final item = CostAdjustment.fromJson({
      'id': 12,
      'target_type': 'VARIANT',
      'target_id': 44,
      'old_cost_base': null,
      'new_cost_base': 12.3400,
      'input_cost': '15.2500',
      'input_currency_id': 3,
      'currencies': {'code': 'EUR', 'decimal_places': 3, 'rounding_increment': '0.005', 'rounding_method': 'UP'},
      'reason': 'Initial cost',
      'created_at': '2026-03-01T10:00:00Z',
    });
    expect(item.oldCostBase, isNull);
    expect(item.newCostBase, '12.34');
    expect(item.inputCost, '15.25');
    expect(item.inputCurrencyCode, 'EUR');
    expect(item.inputCurrencyDecimalPlaces, 3);
    expect(item.inputCurrencyRoundingIncrement, '0.005');
    expect(item.inputCurrencyRoundingMethod, 'UP');
  });

  test('active currency parser retains base and decimal metadata', () {
    final currency = CostCurrency.fromJson({
      'id': 3,
      'code': 'EUR',
      'name': 'Euro',
      'decimal_places': 2,
      'is_base': true,
    });
    expect(currency.id, 3);
    expect(currency.code, 'EUR');
    expect(currency.decimalPlaces, 2);
    expect(currency.isBase, isTrue);
  });
}
