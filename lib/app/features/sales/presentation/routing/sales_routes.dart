import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';

import 'package:accounting_software/app/core/routing/route_item.dart';

/// In-app navigation context from the cashier's active sale route.
final class SalesPosEntry {
  SalesPosEntry({
    required this.branchId,
    required this.branchName,
    required this.onReturnToSale,
    this.sessionId,
    this.sessionLabel,
  });

  final int branchId;
  final String branchName;
  final int? sessionId;
  final String? sessionLabel;
  final VoidCallback onReturnToSale;
  final guard = UnsavedChangesGuard();

  bool get findingReturn => sessionId == null;
}

abstract final class SalesRoutes {
  static const list = RouteItem('/sales', 'sales.history');
  static const returnDetail = RouteItem(
    '/sales/returns/:id',
    'sales.return.detail',
  );
  static const invoiceDetail = RouteItem('/sales/:id', 'sales.invoice.detail');
  static const returnInvoice = RouteItem(
    '/sales/:id/return',
    'sales.invoice.return',
  );
  static const view = Permission('sales.view');
  static const operate = Permission('sales.return');

  static SalesPosEntry? posEntry(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    return extra is SalesPosEntry ? extra : null;
  }

  static Future<void> push(BuildContext context, String location) =>
      context.push<void>(location, extra: posEntry(context));

  static void backToHistory(BuildContext context) {
    if (posEntry(context) != null && context.canPop()) {
      context.pop();
    } else {
      context.go(list.path);
    }
  }

  static String invoice(int id) => '/sales/$id';
  static String createReturn(int id) => '/sales/$id/return';
  static String postedReturn(int id) => '/sales/returns/$id';
}
