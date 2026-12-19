import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_model.dart';

void main() {
  test(
    'maps original amount, currency, base cost, FX and immutable history metadata',
    () {
      final cost = ProductMarketCostModel({
        'id': 51,
        'variant_id': 12,
        'input_amount': '25.5000',
        'input_currency_id': 2,
        'cost_base': '0.0021',
        'exchange_rate': '0.00008333',
        'reason': 'Supplier market quote',
        'created_by': 'user-1',
        'created_at': '2026-12-12T10:00:00Z',
      }).toEntity();

      expect(cost.id, 51);
      expect(cost.variantId, 12);
      expect(cost.inputAmount, '25.5000');
      expect(cost.inputCurrencyId, 2);
      expect(cost.baseCost, '0.0021');
      expect(cost.exchangeRate, '0.00008333');
      expect(cost.reason, 'Supplier market quote');
      expect(cost.createdBy, 'user-1');
      expect(cost.createdAt, '2026-12-12T10:00:00Z');
    },
  );

  test('allows variants with no market cost without fabricating a zero', () {
    final cost = ProductMarketCostModel({
      'variant_id': 13,
      'input_amount': null,
      'input_currency_id': null,
      'cost_base': null,
      'exchange_rate': null,
      'reason': null,
      'created_by': null,
      'created_at': null,
    }).toEntity();

    expect(cost.variantId, 13);
    expect(cost.inputAmount, isNull);
    expect(cost.baseCost, isNull);
    expect(cost.inputCurrencyId, isNull);
  });
}
