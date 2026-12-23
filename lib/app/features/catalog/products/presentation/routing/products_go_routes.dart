import 'package:accounting_software/app/core/foundation/product_tasks/product_work_panel_access.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_route_guard.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/pages/product_quick_setup_page.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/product_quick_setup_access.dart';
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
    pageBuilder: (context, state) => NoTransitionPage(
      child: ProductWizardPage(
        quickSetup:
            state.uri.queryParameters['quick'] == '1' &&
            canUseProductQuickSetup(accessCubit),
      ),
    ),
  ),
  GoRoute(
    path: ProductsRoutes.productQuickSetup.path,
    name: ProductsRoutes.productQuickSetup.name,
    onExit: (context, state) async {
      final scope = UnsavedChangesGuardScope.maybeOf(context);
      if (scope == null) return true;
      final allowed = await scope.guard.confirmBranch(scope.activeBranchIndex);
      if (!allowed || !context.mounted) return false;
      scope.guard.discardBranch(scope.activeBranchIndex);
      return true;
    },
    redirect: (context, state) async {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      if (id == null || id <= 0) return ProductsRoutes.products.path;
      final redirect = await productDetailsReadRedirect(
        accessCubit,
        isAuthenticated,
        context,
        state,
      );
      if (redirect != null || !isAuthenticated()) return redirect;
      return canUseProductQuickSetup(accessCubit)
          ? null
          : AccessRoutes.denied.path;
    },
    pageBuilder: (context, state) => NoTransitionPage(
      child: ProductQuickSetupPage(
        productId: int.parse(state.pathParameters['id']!),
      ),
    ),
  ),
  GoRoute(
    path: ProductsRoutes.productTask.path,
    name: ProductsRoutes.productTask.name,
    redirect: (context, state) async {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      if (id == null || id <= 0 || !AppConfig.productWorkPanel)
        return AccessRoutes.denied.path;
      final accessRedirect = await productDetailsReadRedirect(
        accessCubit,
        isAuthenticated,
        context,
        state,
      );
      if (accessRedirect != null || !isAuthenticated()) return accessRedirect;
      if (!ProductWorkPanelAccess.enabledFor(accessCubit.state))
        return AccessRoutes.denied.path;
      return sl<ProductModuleRegistry>().resolve(
                state.pathParameters['module'] ?? '',
                accessCubit.can,
              ) ==
              null
          ? AccessRoutes.denied.path
          : null;
    },
    pageBuilder: (context, state) {
      final rawScope = state.uri.queryParameters['scope'] ?? '';
      final variant = rawScope.startsWith('variant:')
          ? int.tryParse(rawScope.substring(8))
          : null;
      return NoTransitionPage(
        child: ProductTaskScreen(
          key: ValueKey(state.uri.toString()),
          productId: int.parse(state.pathParameters['id']!),
          module: sl<ProductModuleRegistry>().resolve(
            state.pathParameters['module']!,
            accessCubit.can,
          )!,
          access: accessCubit,
          repository: sl<ProductContextRepository>(),
          initialScope: variant != null && variant > 0
              ? SingleVariant<int>(variant)
              : rawScope.isEmpty
              ? const WholeProduct<int>()
              : Variants<int>({}),
        ),
      );
    },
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
