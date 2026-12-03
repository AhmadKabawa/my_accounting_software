import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/routing/route_registry.dart';
import 'package:accounting_software/app/routing/route_guards.dart';

void main() {
  test(
    'product create and detail destinations are registered as protected routes',
    () {
      final registered = registeredRoutes.map((route) => route.path).toSet();

      expect(registered, contains(ProductsRoutes.newProduct.path));
      expect(registered, contains(ProductsRoutes.productDetails.path));
      expect(protectedRoutes, contains(ProductsRoutes.newProduct.path));
      expect(protectedRoutes, contains(ProductsRoutes.productDetails.path));
      expect(ProductsRoutes.newProduct.path, '/catalog/products/new');
      expect(ProductsRoutes.productDetails.path, '/catalog/products/:id');
      expect(ProductsRoutes.productDetailsPath(42), '/catalog/products/42');
    },
  );

  test(
    'product list remains the only static catalog dashboard destination',
    () {
      expect(ProductsRoutes.all, [ProductsRoutes.products]);
    },
  );
}
