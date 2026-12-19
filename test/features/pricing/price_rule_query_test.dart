import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';

void main() {
  test('price-list filter resets page and can be cleared', () {
    const initial = PriceRuleQuery(page: 3);
    final filtered = initial.copyWith(
      priceListId: 7,
      priceListName: 'Retail',
      page: 1,
    );
    expect(filtered.page, 1);
    expect(filtered.priceListId, 7);
    expect(filtered.hasActiveFilters, isTrue);
    expect(filtered.copyWith(clearPriceList: true).priceListId, isNull);
  });

  test('all supported status filters are preserved and reset correctly', () {
    const initial = PriceRuleQuery();
    final filtered = initial.copyWith(status: PriceRuleStatusFilter.active);
    expect(filtered.status, PriceRuleStatusFilter.active);
    expect(filtered.hasActiveFilters, isTrue);
    expect(filtered.cleared().status, PriceRuleStatusFilter.all);
    expect(
      initial.copyWith(status: PriceRuleStatusFilter.draft).status,
      PriceRuleStatusFilter.draft,
    );
    expect(
      initial.copyWith(status: PriceRuleStatusFilter.disabled).status,
      PriceRuleStatusFilter.disabled,
    );
  });

  test('search and page changes preserve supported filters', () {
    final initial = PriceRuleQuery(
      search: 'winter',
      priceListId: 4,
      priceListName: 'Wholesale',
      status: PriceRuleStatusFilter.active,
      page: 2,
    );
    final next = initial.withPage(3);
    expect(next.page, 3);
    expect(next.priceListId, 4);
    expect(next.status, PriceRuleStatusFilter.active);
    expect(next.withSearch('coat').search, 'coat');
    expect(next.withSearch('coat').page, 1);
  });
}
