import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';

void main() {
  group('CostEntry.fromJson', () {
    test('preserves decimal precision from JSON numbers and strings', () {
      final entry = CostEntry.fromJson({
        'variant_id': 9,
        'currency_id': '2',
        'average_cost': 12.3456,
        'last_purchase_cost': '11.2300',
        'updated_at': '2026-01-02T03:04:05Z',
        'currencies': {'code': 'USD'},
        'product_variants': {
          'sku': 'SKU-9',
          'products': {'id': 5, 'name': 'Product'},
          'colors': {'name': 'Blue'},
          'sizes': {'name': 'M'},
        },
      });

      expect(entry.variantId, 9);
      expect(entry.productId, 5);
      expect(entry.currencyId, 2);
      expect(entry.averageCost, '12.3456');
      expect(entry.lastPurchaseCost, '11.2300');
      expect(entry.currencyCode, 'USD');
      expect(entry.sku, 'SKU-9');
      expect(entry.colorName, 'Blue');
      expect(entry.sizeName, 'M');
    });

    test('keeps a null last purchase cost null', () {
      final entry = CostEntry.fromJson({
        'variant_id': 9,
        'currency_id': 2,
        'average_cost': '0.0000',
        'last_purchase_cost': null,
      });
      expect(entry.averageCost, '0.0000');
      expect(entry.lastPurchaseCost, isNull);
    });
  });
}
