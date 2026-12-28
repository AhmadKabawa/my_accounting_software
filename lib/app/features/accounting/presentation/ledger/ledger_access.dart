import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import '../../domain/ledger_models.dart';

abstract final class LedgerAccess {
  static const journalRead = Permission('accounting.view|accounting.manage|accounting.post');
  static const periodRead = Permission('accounting.view|accounting.manage|finance.view|finance.manage');
  static const manage = Permission('accounting.manage');
  static const post = Permission('accounting.post');

  static bool canOperate(AccessCubit access, int? branch) => access.state.isReady &&
      (branch == null || (access.state.snapshot?.branches.any(
        (b) => b.id == branch && b.canView && b.canOperate,
      ) ?? false));

  static bool canChangePeriod(AccessCubit access) => access.canAll([manage, post]);
  static bool completeScope(AccessCubit access) => access.state.isReady &&
      access.state.snapshot?.isSuperAdmin == true;

  static String? sourcePath(AccessCubit access, JournalEntry row) {
    final id = row.sourceId;
    if (id == null || !access.state.isReady) return null;
    // Existing document details use selected branch or warehouse scope.
    if (row.branchId == null || row.branchId != access.state.selectedBranchId ||
        !(access.state.snapshot?.viewableBranches.any((b) => b.id == row.branchId) ?? false)) return null;
    return switch (row.sourceType) {
      'SALE' when access.can(const Permission('sales.view')) => SalesRoutes.invoice(id),
      'SALES_RETURN' when access.can(const Permission('sales.view')) => SalesRoutes.postedReturn(id),
      'PURCHASE_RETURN' when access.can(ReturnsRoutes.read) => ReturnsRoutes.detailPath(id),
      'PURCHASE' when access.can(const Permission('purchasing.view')) => '/purchasing/invoices/$id',
      'PAYMENT' when access.can(const Permission('finance.payments')) => '/finance/payments/$id',
      'EXPENSE' when access.can(const Permission('finance.view|finance.expenses|accounting.view|reports.view')) => '/finance/expenses/$id',
      'BALANCE_ADJ' when access.can(const Permission('accounting.view|parties.view|balance.adjust|finance.view')) => FinanceRoutes.adjustmentPath(id),
      'STOCK_ADJ' when completeScope(access) && access.can(const Permission('inventory.view|inventory.adjust|accounting.view')) => InventoryRoutes.adjustmentPath(id),
      _ => null,
    };
  }
}
