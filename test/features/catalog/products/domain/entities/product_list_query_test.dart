import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';

void main() {
  group('ProductListQuery', () {
    test('search resets pagination and marks filters active', () {
      const query = ProductListQuery(page: 4);
      final next = query.withSearch('shirt');
      expect(next.search, 'shirt');
      expect(next.page, 1);
      expect(next.hasActiveFilters, isTrue);
    });
    test('cleared query restores filters and keeps sort choice', () {
      const query = ProductListQuery(
        productTypeId: 7,
        brandId: 3,
        status: ProductStatusFilter.archived,
        sortField: ProductSortField.createdAt,
        sortAscending: false,
      );
      final cleared = query.cleared();
      expect(cleared.hasActiveFilters, isFalse);
      expect(cleared.sortField, ProductSortField.createdAt);
      expect(cleared.sortAscending, isFalse);
    });
  });
}
