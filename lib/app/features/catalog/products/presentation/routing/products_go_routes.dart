import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/pages/products_screen.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

List<RouteBase> buildProductsGoRoutes() => [
  GoRoute(
    path: ProductsRoutes.products.path,
    name: ProductsRoutes.products.name,
    pageBuilder: (context, state) => NoTransitionPage(
      child: ProductsScreen(
        initialQuery: ProductsRoutes.fromQueryParameters(
          state.uri.queryParameters,
        ),
      ),
    ),
  ),
];
