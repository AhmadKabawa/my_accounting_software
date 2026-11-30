import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/option_sets/domain/entity/option_set_list_query.dart';

void main() {
  test('option set query resets page and clears filters', () {
    const query = OptionSetListQuery(
      search: 'size',
      status: OptionSetStatusFilter.inactive,
      page: 4,
    );
    expect(query.withSearch('color').page, 1);
    final cleared = query.cleared();
    expect(cleared.search, isEmpty);
    expect(cleared.status, OptionSetStatusFilter.all);
    expect(cleared.page, 1);
  });

  test('option set sorting is limited to supported scalar columns', () {
    const query = OptionSetListQuery();
    final sorted = query.withSort(OptionSetSortField.name, false);
    expect(sorted.sortField, OptionSetSortField.name);
    expect(sorted.sortAscending, isFalse);
    expect(sorted.page, 1);
    expect(OptionSetSortField.tryParse('name'), OptionSetSortField.name);
    expect(OptionSetSortField.tryParse('optionCount'), isNull);
    expect(OptionSetSortField.values, hasLength(1));
    expect(OptionSetSortField.tryParse('unknown'), isNull);
  });
}
