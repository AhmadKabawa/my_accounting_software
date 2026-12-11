import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';

void main() {
  test('all-scope is a filter distinct from no scope filter', () {
    const initial = PriceRuleQuery();
    final allScope = initial.copyWith(scope: PriceRuleScopeFilter.all, page: 1);
    expect(initial.hasActiveFilters, isFalse);
    expect(allScope.hasActiveFilters, isTrue);
    expect(allScope.scope, PriceRuleScopeFilter.all);
    expect(allScope.cleared().scope, PriceRuleScopeFilter.any);
  });

  test('target-currency filter resets page and remains exclusive with price list', () {
    const initial = PriceRuleQuery(page: 4);
    final filtered = initial.copyWith(targetCurrencyId: 3, targetCurrencyCode: 'USD', page: 1);
    expect(filtered.targetCurrencyId, 3);
    expect(filtered.targetCurrencyCode, 'USD');
    expect(filtered.page, 1);
    expect(filtered.hasActiveFilters, isTrue);
    expect(filtered.cleared().targetCurrencyId, isNull);
  });

  test('price-list filter resets page and can be cleared', () {
    const initial = PriceRuleQuery(page: 3);
    final filtered = initial.copyWith(priceListId: 7, priceListName: 'Retail', page: 1);
    expect(filtered.page, 1);
    expect(filtered.priceListId, 7);
    expect(filtered.hasActiveFilters, isTrue);
    expect(filtered.copyWith(clearPriceList: true).priceListId, isNull);
  });
}
