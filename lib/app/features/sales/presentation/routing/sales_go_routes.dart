import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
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

  SalesPosEntry? pos(GoRouterState state) {
    final extra = state.extra;
    return extra is SalesPosEntry ? extra : null;
  }

  Widget frame(GoRouterState state, Widget child) {
    final entry = pos(state);
    if (entry == null) return child;
    return _SalesPosFrame(entry: entry, child: child);
  }

  return [
    GoRoute(
      path: SalesRoutes.list.path,
      name: SalesRoutes.list.name,
      redirect: (_, state) {
        if (state.uri.path.endsWith('/return')) return null;
        return guard(SalesRoutes.view) ??
            (pos(state)?.findingReturn == true
                ? guard(SalesRoutes.operate)
                : null);
      },
      builder: (_, state) => frame(state, SalesHistoryPage(pos: pos(state))),
      routes: [
        GoRoute(
          path: 'returns/:id',
          name: SalesRoutes.returnDetail.name,
          redirect: (_, _) => guard(SalesRoutes.view),
          builder: (_, state) => frame(
            state,
            SalesDetailPage(
              key: state.pageKey,
              id: id(state),
              returns: true,
              printOnOpen: state.uri.queryParameters['print'] == '1',
              originalPrint: state.uri.queryParameters['original'] == '1',
            ),
          ),
        ),
        GoRoute(
          path: ':id/return',
          name: SalesRoutes.returnInvoice.name,
          redirect: (_, _) => guard(SalesRoutes.operate),
          onExit: (context, state) async {
            final entry = pos(state);
            if (entry != null) {
              final allowed = await entry.guard.confirmBranch(0);
              if (allowed) entry.guard.discardBranch(0);
              return allowed;
            }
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
              frame(state, SalesReturnPage(key: state.pageKey, id: id(state))),
        ),
        GoRoute(
          path: ':id',
          name: SalesRoutes.invoiceDetail.name,
          redirect: (_, _) => guard(SalesRoutes.view),
          builder: (_, state) => frame(
            state,
            SalesDetailPage(
              key: state.pageKey,
              id: id(state),
              printOnOpen: state.uri.queryParameters['print'] == '1',
            ),
          ),
        ),
      ],
    ),
  ];
}

class _SalesPosFrame extends StatelessWidget {
  const _SalesPosFrame({required this.entry, required this.child});

  final SalesPosEntry entry;
  final Widget child;

  @override
  Widget build(BuildContext context) => UnsavedChangesGuardScope(
    guard: entry.guard,
    activeBranchIndex: 0,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.all(context.ui.spacing.sm),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  SalesKeys.backToPos,
                  icon: AppIcons.back,
                  variant: AppButtonVariant.outlined,
                  onPressed: entry.onReturnToSale,
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}
