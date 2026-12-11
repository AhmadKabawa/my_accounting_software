import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';

void main() {
  group('ProductVariantPricingModel', () {
    test('maps nullable costs, rule and manual price safely', () {
      final entity = ProductVariantPricingModel({
        'variant_id': 12, 'sku': 'SKU-12', 'color_name': 'Black',
        'size_name': 'M', 'is_active': true, 'quantity_on_hand': '4.0000',
        'manual_price': '125.5000', 'manual_price_id': 31,
        'manual_valid_from': '2026-12-11T10:00:00Z',
        'has_future_price': true, 'effective_price': '125.5',
        'effective_currency_id': 2, 'price_source': 'MANUAL',
        'winning_rule_id': null, 'winning_rule_name': null,
        'last_purchase_cost': null, 'average_cost': null, 'profit_margin': null,
      }).toEntity();

      expect(entity.variantId, 12);
      expect(entity.sku, 'SKU-12');
      expect(entity.manualPriceId, 31);
      expect(entity.hasFuturePrice, isTrue);
      expect(entity.priceSource, 'MANUAL');
      expect(entity.lastPurchaseCost, isNull);
      expect(entity.averageCost, isNull);
      expect(entity.profitMargin, isNull);
    });

    test('preserves NO_RATE and cost visibility fields when supplied', () {
      final entity = ProductVariantPricingModel({
        'variant_id': '13', 'sku': 'SKU-13', 'is_active': false,
        'quantity_on_hand': 0, 'has_future_price': false,
        'price_source': 'NO_RATE', 'effective_currency_id': 2,
        'last_purchase_cost': '80.25', 'average_cost': '75.10',
        'profit_margin': null,
      }).toEntity();

      expect(entity.priceSource, 'NO_RATE');
      expect(entity.isActive, isFalse);
      expect(entity.lastPurchaseCost, '80.25');
      expect(entity.averageCost, '75.10');
      expect(entity.effectivePrice, isNull);
    });
  });

  test('maps bulk mutation result and clear result shape', () {
    final set = ProductPriceMutationModel({
      'updated_count': 4, 'deleted_future_count': 2,
    }).toEntity();
    final clear = ProductPriceMutationModel({
      'closed_count': 3, 'deleted_future_count': 1,
    }).toEntity();
    expect(set.updatedCount, 4);
    expect(set.deletedFutureCount, 2);
    expect(clear.updatedCount, 3);
    expect(clear.deletedFutureCount, 1);
  });

  test('maps cost preview with and without stock valuation', () {
    final withStock = ProductCostPreviewModel({
      'variant_id': 5, 'quantity_on_hand': '3', 'old_average_cost': '20',
      'new_average_cost': '25', 'valuation_delta': '15',
    }).toEntity();
    final withoutStock = ProductCostPreviewModel({
      'variant_id': 6, 'quantity_on_hand': '0', 'old_average_cost': null,
      'new_average_cost': '25', 'valuation_delta': null,
    }).toEntity();
    expect(withStock.valuationDelta, '15');
    expect(withoutStock.quantityOnHand, '0');
    expect(withoutStock.oldAverageCost, isNull);
    expect(withoutStock.valuationDelta, isNull);
  });
}
