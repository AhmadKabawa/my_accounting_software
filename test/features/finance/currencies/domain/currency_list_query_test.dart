import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';

void main() {
  test('default sort is code ascending and filters are server query state', () {
    expect(CurrencySortField.createdAt.column, 'created_at');
    const q = CurrencyListQuery();
    expect(q.sortField, CurrencySortField.code);
    expect(q.sortAscending, isTrue);
    expect(q.hasActiveFilters, isFalse);
    final filtered = q.copyWith(
      countryId: 44,
      status: CurrencyStatusFilter.active,
    );
    expect(filtered.hasActiveFilters, isTrue);
    expect(filtered.countryId, 44);
    expect(filtered.status, CurrencyStatusFilter.active);
    final cleared = filtered.cleared();
    expect(cleared.hasActiveFilters, isFalse);
    expect(cleared.countryId, isNull);
    expect(cleared.page, 1);
  });
}
