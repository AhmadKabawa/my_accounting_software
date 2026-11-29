import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

void main() {
  test('sort field and direction are part of query identity', () {
    const query = ProductTypeListQuery();
    final sorted = query.withSort(
      field: ProductTypeSortField.usage,
      ascending: false,
    );

    expect(
      sorted.sortCriteria.criteria.first.field,
      ProductTypeSortField.usage,
    );
    expect(sorted.sortCriteria.criteria.first.ascending, isFalse);
    expect(sorted.page, 1);
    expect(sorted, isNot(query));
    expect(ProductTypeSortField.tryParse('name'), ProductTypeSortField.name);
    expect(ProductTypeSortField.tryParse('missing'), isNull);
  });

  test('clearing filters preserves the selected multi-sort criteria', () {
    final query = const ProductTypeListQuery().withSort(
      field: ProductTypeSortField.name,
      ascending: false,
    );

    final cleared = query.cleared();
    expect(cleared.sortCriteria, query.sortCriteria);
    expect(
      cleared.sortCriteria
          .promote(ProductTypeSortField.usage, SortDirection.ascending)
          .criteria
          .map((criterion) => criterion.field),
      [
        ProductTypeSortField.usage,
        ProductTypeSortField.name,
        ProductTypeSortField.sortOrder,
      ],
    );
  });
}
