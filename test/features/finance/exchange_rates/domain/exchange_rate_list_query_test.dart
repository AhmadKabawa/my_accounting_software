import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';

void main() {
  test('default sort is latest rate date first', () {
    const q = ExchangeRateListQuery();
    expect(q.sortField, ExchangeRateSortField.rateDate);
    expect(q.sortAscending, isFalse);
  });
  test('filters and date range are reset together', () {
    final q = ExchangeRateListQuery(
      fromCurrencyId: 1,
      toCurrencyId: 2,
      source: ExchangeRateSourceFilter.bank,
      approval: ExchangeRateApprovalFilter.approved,
      dateFrom: DateTime(2026, 1, 1),
      dateTo: DateTime(2026, 1, 31),
    );
    expect(q.hasActiveFilters, isTrue);
    final cleared = q.cleared();
    expect(cleared.hasActiveFilters, isFalse);
    expect(cleared.fromCurrencyId, isNull);
    expect(cleared.dateTo, isNull);
  });
}
