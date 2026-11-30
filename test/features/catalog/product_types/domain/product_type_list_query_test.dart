import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/product_types_endpoints.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';

void main() {
  test('sort field and direction are part of query identity', () {
    const query = ProductTypeListQuery();
    final sorted = query.withSort(
      field: ProductTypeSortField.name,
      ascending: false,
    );

    expect(sorted.sortField, ProductTypeSortField.name);
    expect(sorted.sortAscending, isFalse);
    expect(sorted.page, 1);
    expect(sorted, isNot(query));
    expect(ProductTypeSortField.tryParse('name'), ProductTypeSortField.name);
    expect(ProductTypeSortField.tryParse('missing'), isNull);
    expect(ProductTypeSortField.tryParse('usage'), isNull);
    expect(ProductTypeSortField.values, hasLength(2));
    expect(
      ProductTypeEndpoints.orderFor(const ProductTypeListQuery()),
      'sort_order.asc,name.asc,id.asc',
    );
    expect(
      ProductTypeEndpoints.orderFor(sorted),
      'name.desc,id.asc',
    );
  });

  test('clearing filters restores default sort', () {
    final query = const ProductTypeListQuery().withSort(
      field: ProductTypeSortField.name,
      ascending: false,
    );

    final cleared = query.cleared();
    expect(cleared.sortField, ProductTypeSortField.sortOrder);
    expect(cleared.sortAscending, isTrue);
  });
}
