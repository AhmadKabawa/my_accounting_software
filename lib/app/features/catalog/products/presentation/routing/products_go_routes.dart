import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_route_guard.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/pages/products_screen.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

List<RouteBase> buildProductsGoRoutes({
  required AccessCubit accessCubit,
  required bool Function() isAuthenticated,
}) => [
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
  GoRoute(
    path: ProductsRoutes.newProduct.path,
    name: ProductsRoutes.newProduct.name,
    redirect: (context, state) =>
        productCreateRedirect(accessCubit, isAuthenticated, context, state),
    pageBuilder: (context, state) =>
        const NoTransitionPage(child: ProductWizardPage()),
  ),
  GoRoute(
    path: ProductsRoutes.productDetails.path,
    onExit: (context, state) async {
      final scope = UnsavedChangesGuardScope.maybeOf(context);
      if (scope == null) return true;
      final allowed = await scope.guard.confirmBranch(scope.activeBranchIndex);
      if (!allowed || !context.mounted) return false;
      scope.guard.discardBranch(scope.activeBranchIndex);
      return true;
    },
    name: ProductsRoutes.productDetails.name,
    redirect: (context, state) {
      final productId = int.tryParse(state.pathParameters['id'] ?? '');
      if (productId == null || productId <= 0) {
        return ProductsRoutes.products.path;
      }
      return productDetailsReadRedirect(
        accessCubit,
        isAuthenticated,
        context,
        state,
      );
    },
    pageBuilder: (context, state) => NoTransitionPage(
      child: ProductDetailsPage(
        productId: int.parse(state.pathParameters['id']!),
        previewScopeBuilder: ProductPreviewScope.new,
        previewColumnBuilder: ProductPreviewColumn.new,
      ),
    ),
  ),
];
