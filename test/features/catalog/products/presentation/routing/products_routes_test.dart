import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/routing/route_registry.dart';

void main() {
  test('products list route is part of the registered protected destinations', () {
    expect(ProductsRoutes.products.path, '/catalog/products');
    expect(buildRegisteredRouteRegistry().map((route) => route.path), contains('/catalog/products'));
  });
}
