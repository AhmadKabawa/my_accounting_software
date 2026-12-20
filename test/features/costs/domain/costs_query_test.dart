import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';

void main() {
  test('defaults to updated_at descending', () {
    const query = CostsQuery();
    expect(query.sort, 'updated_at');
    expect(query.ascending, isFalse);
    expect(query.page, 1);
  });

  test('search resets the page and currency remains filterable', () {
    const query = CostsQuery(page: 4, currencyId: 7);
    final searched = query.withSearch('shoe');
    expect(searched.page, 1);
    expect(searched.search, 'shoe');
    expect(searched.currencyId, 7);
  });

  test('clearing filters preserves sort and page size', () {
    const query = CostsQuery(
      page: 3,
      pageSize: 50,
      sort: 'average_cost',
      ascending: true,
      search: 'shirt',
      currencyId: 2,
    );
    final cleared = query.cleared();
    expect(cleared.search, isEmpty);
    expect(cleared.currencyId, isNull);
    expect(cleared.page, 1);
    expect(cleared.pageSize, 50);
    expect(cleared.sort, 'average_cost');
    expect(cleared.ascending, isTrue);
  });

  test('allows only the specified sort fields', () {
    expect(
      () => CostsQuery(sort: 'product_name'),
      throwsAssertionError,
    );
  });
}
