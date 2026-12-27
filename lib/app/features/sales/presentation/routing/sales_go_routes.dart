import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_detail_page.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_history_page.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_return_page.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';

List<RouteBase> buildSalesGoRoutes(AccessCubit access) {
  String? guard(Permission permission) =>
      access.state.isReady && !access.can(permission)
      ? AccessRoutes.denied.path
      : null;

  int id(GoRouterState state) =>
      int.tryParse(state.pathParameters['id'] ?? '') ?? 0;

  return [
    GoRoute(
      path: SalesRoutes.list.path,
      name: SalesRoutes.list.name,
      redirect: (_, state) =>
          state.uri.path.endsWith('/return') ? null : guard(SalesRoutes.view),
      builder: (_, _) => const SalesHistoryPage(),
      routes: [
        GoRoute(
          path: 'returns/:id',
          name: SalesRoutes.returnDetail.name,
          redirect: (_, _) => guard(SalesRoutes.view),
          builder: (_, state) => SalesDetailPage(
            key: state.pageKey,
            id: id(state),
            returns: true,
            printOnOpen: state.uri.queryParameters['print'] == '1',
            originalPrint: state.uri.queryParameters['original'] == '1',
          ),
        ),
        GoRoute(
          path: ':id/return',
          name: SalesRoutes.returnInvoice.name,
          redirect: (_, _) => guard(SalesRoutes.operate),
          onExit: (context, _) async {
            final scope = UnsavedChangesGuardScope.maybeOf(context);
            if (scope == null) return true;
            final allowed = await scope.guard.confirmBranch(
              scope.activeBranchIndex,
            );
            if (!allowed || !context.mounted) return false;
            scope.guard.discardBranch(scope.activeBranchIndex);
            return true;
          },
          builder: (_, state) =>
              SalesReturnPage(key: state.pageKey, id: id(state)),
        ),
        GoRoute(
          path: ':id',
          name: SalesRoutes.invoiceDetail.name,
          redirect: (_, _) => guard(SalesRoutes.view),
          builder: (_, state) => SalesDetailPage(
            key: state.pageKey,
            id: id(state),
            printOnOpen: state.uri.queryParameters['print'] == '1',
          ),
        ),
      ],
    ),
  ];
}
