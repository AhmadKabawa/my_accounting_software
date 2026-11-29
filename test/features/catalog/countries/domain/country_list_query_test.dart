import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';

void main() {
  test('search and status filters are tracked and cleared', () {
    const query = CountryListQuery(
      search: 'Japan',
      status: CountryStatusFilter.inactive,
    );

    expect(query.hasActiveFilters, isTrue);
    expect(query.withSearch('Korea').search, 'Korea');
    expect(query.withPage(2).page, 2);

    final cleared = query.cleared();
    expect(cleared.hasActiveFilters, isFalse);
    expect(cleared.status, CountryStatusFilter.all);
    expect(cleared.search, isEmpty);
  });
}
