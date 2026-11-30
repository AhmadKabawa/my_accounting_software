import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/routing/route_registry.dart';

void main() {
  test('products list route is part of the registered destinations', () {
    expect(ProductsRoutes.products.path, '/catalog/products');
    expect(
      buildRouteRegistry().map((route) => route.path),
      contains('/catalog/products'),
    );
  });

  test(
    'query parameters round-trip search, filters, sorting and pagination',
    () {
      const query = ProductListQuery(
        search: 'summer set',
        productTypeId: 3,
        productTypeLabel: 'Swimwear',
        brandId: 2,
        brandLabel: 'VAUDE',
        status: ProductStatusFilter.archived,
        sortField: ProductSortField.createdAt,
        sortAscending: false,
        page: 4,
        pageSize: 50,
      );
      final restored = ProductsRoutes.fromQueryParameters(
        ProductsRoutes.queryParameters(query),
      );
      expect(restored, query);
      expect(
        ProductsRoutes.fromQueryParameters({'page': '0', 'pageSize': '7'}).page,
        1,
      );
      expect(
        ProductsRoutes.fromQueryParameters({
          'page': '0',
          'pageSize': '7',
        }).pageSize,
        AppConfig.defaultPageSize,
      );
    },
  );
}
