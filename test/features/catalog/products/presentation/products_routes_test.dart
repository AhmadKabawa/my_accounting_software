import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

void main() {
  test(
    'round-trips updated-date sorting and product filters through the URL',
    () {
      const query = ProductListQuery(
        productTypeId: 5,
        brandId: 7,
        status: ProductStatusFilter.published,
        sortField: ProductSortField.updatedAt,
        sortAscending: false,
        page: 2,
        pageSize: 50,
      );

      final parameters = ProductsRoutes.queryParameters(query);
      final restored = ProductsRoutes.fromQueryParameters(parameters);

      expect(restored, query);
    },
  );
}
