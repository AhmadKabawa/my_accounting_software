import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_draft_validator.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

void main() {
  test('price list requires name, code and currency', () {
    const draft = PriceListDraft(name: '', code: '', currencyId: 0, priceType: 'retail', isActive: true);
    expect(PricingDraftValidator.priceList(draft).keys, containsAll(['name','code','currency']));
  });

  test('margin must be below 100 while markup accepts any non-negative percentage', () {
    const margin = PriceRuleDraft(name: 'Rule', code: 'R1', calculationMethod: 'margin',
      percentage: '100', costBasis: 'last_purchase', priority: 1, isActive: true,
      productTypeId: null, categoryId: null, brandId: null, productId: null,
      priceListId: null, targetCurrencyId: null);
    const markup = PriceRuleDraft(name: 'Rule', code: 'R2', calculationMethod: 'markup',
      percentage: '250', costBasis: 'average', priority: 1, isActive: false,
      productTypeId: null, categoryId: null, brandId: null, productId: null,
      priceListId: null, targetCurrencyId: null);
    expect(PricingDraftValidator.priceRule(margin).containsKey('percentage'), isTrue);
    expect(PricingDraftValidator.priceRule(markup), isEmpty);
  });

  test('active non-system rules require a price list and one target', () {
    const draft = PriceRuleDraft(name: 'Global', code: 'GLOBAL',
      calculationMethod: 'markup', percentage: '10', costBasis: 'last_purchase',
      priority: 1, isActive: true, productTypeId: null, categoryId: null,
      brandId: null, productId: null, priceListId: null, targetCurrencyId: null);
    expect(PricingDraftValidator.priceRule(draft).keys,
      containsAll(['priceList', 'scope']));
  });

  test('fixed system rule may remain targetless', () {
    const draft = PriceRuleDraft(name: 'System', code: 'SYSTEM',
      calculationMethod: 'markup', percentage: '10', costBasis: 'last_purchase',
      priority: 1, isActive: true, productTypeId: null, categoryId: null,
      brandId: null, productId: null, priceListId: null, targetCurrencyId: null,
      isSystem: true);
    expect(PricingDraftValidator.priceRule(draft), isEmpty);
  });
}
