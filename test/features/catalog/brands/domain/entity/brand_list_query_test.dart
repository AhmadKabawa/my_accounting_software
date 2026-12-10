import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_list_query.dart';

void main() {
  test('only backend-supported sort fields can be parsed', () {
    expect(BrandSortField.tryParse('name'), BrandSortField.name);
    expect(BrandSortField.tryParse('status'), BrandSortField.status);
    expect(BrandSortField.tryParse('updated'), BrandSortField.updated);
    expect(BrandSortField.tryParse('newest'), isNull);
  });

  test('withSort updates the primary field and direction', () {
    const base = BrandListQuery(page: 4);
    for (final field in BrandSortField.values) {
      for (final ascending in [true, false]) {
        final actual = base.withSort(field: field, ascending: ascending);
        expect(actual.sortField, field);
        expect(actual.sortAscending, ascending);
        expect(
          actual.sorts.skip(1),
          field == BrandSortField.name
              ? isEmpty
              : [const BrandSort(BrandSortField.name, true)],
        );
      }
    }
  });

  test('withSorts retains every distinct criterion in priority order', () {
    const expected = [
      BrandSort(BrandSortField.status, false),
      BrandSort(BrandSortField.newest, true),
      BrandSort(BrandSortField.updated, false),
      BrandSort(BrandSortField.name, true),
    ];
    final query = const BrandListQuery().withSorts(expected);
    expect(query.sorts, expected);
  });

  test(
    'withSort promotes a criterion without discarding the remaining ones',
    () {
      final base = const BrandListQuery().withSorts([
        const BrandSort(BrandSortField.status, false),
        const BrandSort(BrandSortField.updated, true),
      ]);

      expect(
        base.withSort(field: BrandSortField.updated, ascending: false).sorts,
        [
          const BrandSort(BrandSortField.updated, false),
          const BrandSort(BrandSortField.status, false),
        ],
      );
    },
  );
}

