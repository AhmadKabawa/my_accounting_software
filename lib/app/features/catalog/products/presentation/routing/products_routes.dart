import 'package:accounting_software/app/core/routing/route_item.dart';
abstract final class ProductsRoutes {
  static const products = RouteItem('/catalog/products', 'catalog.products');
  static const List<RouteItem> all = [products];
}
