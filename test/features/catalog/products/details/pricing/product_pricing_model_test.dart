import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';

void main() {
  group('ProductVariantPricingModel', () {
    test('maps nullable costs, rule and manual price safely', () {
      final entity = ProductVariantPricingModel({
        'variant_id': 12,
        'sku': 'SKU-12',
        'color_name': 'Black',
        'size_name': 'M',
        'is_active': true,
        'quantity_on_hand': '4.0000',
        'manual_price': '125.5000',
        'manual_price_id': 31,
        'manual_valid_from': '2026-12-11T10:00:00Z',
        'has_future_price': true,
        'effective_price': '125.5',
        'effective_currency_id': 2,
        'price_source': 'MANUAL',
        'winning_rule_id': null,
        'winning_rule_name': null,
        'last_purchase_cost': null,
        'average_cost': null,
        'profit_margin': null,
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
        'variant_id': '13',
        'sku': 'SKU-13',
        'is_active': false,
        'quantity_on_hand': 0,
        'has_future_price': false,
        'price_source': 'NO_RATE',
        'effective_currency_id': 2,
        'last_purchase_cost': '80.25',
        'average_cost': '75.10',
        'profit_margin': null,
      }).toEntity();

      expect(entity.priceSource, 'NO_RATE');
      expect(entity.isActive, isFalse);
      expect(entity.lastPurchaseCost, '80.25');
      expect(entity.averageCost, '75.10');
      expect(entity.effectivePrice, isNull);
    });
  });

  test(
    'maps rule price status and masks optional pricing details when absent',
    () {
      final ok = ProductRulePricingModel({
        'variant_id': 41,
        'rule_id': 9,
        'rule_name': 'Markup 20',
        'rule_method': 'markup',
        'rule_percentage': '20.0000',
        'rule_cost_basis': 'average',
        'base_cost': '50.00',
        'rule_price': '60.00',
        'rule_status': 'OK',
      }).toEntity();
      expect(ok.variantId, 41);
      expect(ok.ruleName, 'Markup 20');
      expect(ok.status, ProductRulePriceStatus.ok);
      expect(ok.rulePrice, '60.00');
      final noCost = ProductRulePricingModel({
        'variant_id': 42,
        'rule_id': 9,
        'rule_name': 'Markup 20',
        'rule_status': 'NO_COST',
      }).toEntity();
      expect(noCost.status, ProductRulePriceStatus.noCost);
      expect(noCost.rulePercentage, isNull);
      expect(noCost.baseCost, isNull);
      final noRate = ProductRulePricingModel({
        'variant_id': 43,
        'rule_id': 9,
        'rule_name': 'Markup 20',
        'rule_status': 'NO_RATE',
      }).toEntity();
      expect(noRate.status, ProductRulePriceStatus.noRate);
      final noRule = ProductRulePricingModel({
        'variant_id': 44,
        'rule_status': 'NO_RULE',
      }).toEntity();
      expect(noRule.status, ProductRulePriceStatus.noRule);
    },
  );

  test('maps applicable rule ranking and scope', () {
    final rule = ProductApplicableRuleModel({
      'rule_id': 8,
      'rule_name': 'Product markup',
      'rule_method': 'markup',
      'rule_percentage': '15',
      'priority': 2,
      'rank': 1,
      'is_winning': true,
      'scope_type': 'product',
      'rule_cost_basis': 'last_purchase',
    }).toEntity();
    expect(rule.rank, 1);
    expect(rule.isWinning, isTrue);
    expect(rule.scopeType, 'product');
    expect(rule.priority, 2);

    final tagged = ProductApplicableRuleModel({
      'rule_id': 9,
      'rule_name': 'Tagged rule',
      'rule_method': 'markup',
      'rule_percentage': '12',
      'priority': 3,
      'rank': 2,
      'is_winning': false,
      'scope_type': 'tag',
      'rule_cost_basis': 'average',
    }).toEntity();
    expect(tagged.scopeType, 'tag');
    expect(tagged.isWinning, isFalse);
  });

  test('maps matched targets and winning price lists for a product rule', () {
    final assignment = ProductRuleAssignmentModel({
      'rule_id': 8,
      'has_direct_target': true,
      'matched_via': [
        {
          'target_type': 'product',
          'target_id': 11,
          'target_name': 'Test product',
        },
        {
          'target_type': 'category',
          'target_id': 4,
          'target_name': 'Accessories',
        },
      ],
      'price_list_ids': [2, 4],
      'winning_price_list_ids': [2],
    }).toEntity();
    expect(assignment.ruleId, 8);
    expect(assignment.hasDirectTarget, isTrue);
    expect(assignment.matchedVia, ['Test product', 'Accessories']);
    expect(assignment.priceListIds, [2, 4]);
    expect(assignment.winningPriceListIds, [2]);
  });

  test(
    'maps get_product_pricing_detail fixed non-base and rule-derived rows',
    () {
      final fixed = ProductPricingDetailModel({
        'variant_id': 12,
        'sku': 'TSH-001-BLK-M',
        'effective_price': '10.00',
        'effective_currency_id': 1,
        'price_source': 'manual',
        'manual_price': '10.00',
        'manual_price_id': 77,
        'original_amount': '1550',
        'original_currency_id': 2,
        'entry_source': 'manual',
        'fixed_non_base': true,
      }).toEntity();
      expect(fixed.variantId, 12);
      expect(fixed.effectivePrice, '10.00');
      expect(fixed.effectiveCurrencyId, 1);
      expect(fixed.originalAmount, '1550');
      expect(fixed.originalCurrencyId, 2);
      expect(fixed.fixedNonBase, isTrue);

      final derived = ProductPricingDetailModel({
        'variant_id': 13,
        'effective_price': '12.50',
        'effective_currency_id': 1,
        'price_source': 'rule',
        'original_amount': null,
        'original_currency_id': 1,
        'entry_source': 'rule',
        'fixed_non_base': false,
      }).toEntity();
      expect(derived.priceSource, 'rule');
      expect(derived.originalAmount, isNull);
      expect(derived.fixedNonBase, isFalse);
    },
  );

  test('maps bulk mutation result and clear result shape', () {
    final set = ProductPriceMutationModel({
      'updated_count': 4,
      'deleted_future_count': 2,
    }).toEntity();
    final clear = ProductPriceMutationModel({
      'closed_count': 3,
      'deleted_future_count': 1,
    }).toEntity();
    expect(set.updatedCount, 4);
    expect(set.deletedFutureCount, 2);
    expect(clear.updatedCount, 3);
    expect(clear.deletedFutureCount, 1);
  });

  test('maps cost preview with and without stock valuation', () {
    final withStock = ProductCostPreviewModel({
      'variant_id': 5,
      'quantity_on_hand': '3',
      'old_average_cost': '20',
      'new_average_cost': '25',
      'valuation_delta': '15',
    }).toEntity();
    final withoutStock = ProductCostPreviewModel({
      'variant_id': 6,
      'quantity_on_hand': '0',
      'old_average_cost': null,
      'new_average_cost': '25',
      'valuation_delta': null,
    }).toEntity();
    expect(withStock.valuationDelta, '15');
    expect(withoutStock.quantityOnHand, '0');
    expect(withoutStock.oldAverageCost, isNull);
    expect(withoutStock.valuationDelta, isNull);
  });
}
