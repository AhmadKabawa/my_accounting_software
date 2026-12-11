import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';

void main() {
  test('server filters reset the page and clear preserves sort', () {
    const initial = PriceListQuery(page: 4, sort: 'code', ascending: false);
    final filtered = initial.copyWith(type: PriceListTypeFilter.wholesale, page: 1);
    expect(filtered.page, 1);
    expect(filtered.type, PriceListTypeFilter.wholesale);
    expect(filtered.sort, 'code');
    expect(filtered.ascending, isFalse);
    final cleared = filtered.cleared();
    expect(cleared.hasActiveFilters, isFalse);
    expect(cleared.sort, 'code');
    expect(cleared.ascending, isFalse);
  });
}
