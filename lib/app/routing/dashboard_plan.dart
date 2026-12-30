import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/accounting/presentation/routing/accounting_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:accounting_software/app/features/reports/presentation/routing/reports_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';

/// Compose feature-owned routes and policies here, before starting any read.
DashboardPlan? buildDashboardPlan(AccessCubit access, List<RouteItem> routes) {
  final state = access.state;
  final snapshot = state.snapshot;
  if (!state.isReady || snapshot == null) return null;
  final branch = snapshot.viewableBranches
      .where((b) => b.id == state.selectedBranchId)
      .firstOrNull;
  if (branch == null) return null;
  bool registered(RouteItem target) => routes.any(
    (route) => route.path == target.path && route.name == target.name,
  );
  final warehouses = [
    for (final warehouse in snapshot.warehouses)
      if (warehouse.branchId == branch.id &&
          (warehouse.type != 'CENTRAL' ||
              access.can(Permissions.warehouse.centralAccess)))
        warehouse.id,
  ];
  final pos =
      access.canOperate(Permissions.pos.session) &&
      snapshot.posTerminals.any((terminal) => terminal.branchId == branch.id);
  final purchases = access.canAny([
    Permissions.purchasing.view,
    Permissions.purchasing.create,
    Permissions.purchasing.post,
  ]);
  final inventory = Permissions.inventory;
  final payments = Permissions.finance.payments;
  // POS also uses finance.payments. Only surface office vouchers with
  // independent finance/accounting access (S81-AC1).
  final office = access.canAny([
    Permissions.finance.view,
    Permissions.finance.manage,
    Permissions.accounting.view,
  ]);
  final vouchers =
      office && access.can(payments) && registered(FinanceRoutes.payments);
  final canPay =
      office &&
      access.canOperate(payments) &&
      registered(FinanceRoutes.newPayment);
  final canBuy =
      access.canOperate(Permissions.purchasing.create) &&
      PurchaseInvoiceAccess.receivingWarehouseIds(
        snapshot,
      ).any(warehouses.contains);
  return DashboardPlan(
    scope: DashboardScope(
      branch: branch.id,
      user: snapshot.userId,
      warehouses: warehouses,
      showSalesAmounts:
          access.can(SalesRoutes.view) &&
          (office || access.can(ReportsRoutes.read)),
      showShiftSales: access.can(SalesRoutes.view),
    ),
    branchName: branch.name,
    indicators: {
      if (pos && registered(PosRoutes.home)) Indicator.shift: PosRoutes.home,
      if (access.can(SalesRoutes.view) && registered(SalesRoutes.list))
        Indicator.sales: SalesRoutes.list,
      if (warehouses.isNotEmpty &&
          access.can(inventory.view) &&
          registered(InventoryRoutes.balances))
        Indicator.lowStock: InventoryRoutes.balances,
      if (warehouses.isNotEmpty &&
          access.canAny([
            inventory.view,
            inventory.transfer,
            inventory.transferApprove,
          ]) &&
          registered(InventoryRoutes.transfers))
        Indicator.inbound: InventoryRoutes.transfers,
      if (purchases && registered(PurchaseInvoicesRoutes.list)) ...{
        Indicator.postedPurchases: PurchaseInvoicesRoutes.list,
        Indicator.purchases: PurchaseInvoicesRoutes.list,
      },
      if (vouchers) ...{
        Indicator.receipts: FinanceRoutes.payments,
        Indicator.supplierPayments: FinanceRoutes.payments,
        Indicator.vouchers: FinanceRoutes.payments,
      },
    },
    tasks: {
      if (canBuy && registered(PurchaseInvoicesRoutes.create))
        Task.purchase: PurchaseInvoicesRoutes.create.path,
      if (canPay) ...{
        Task.receipt: FinanceRoutes.openNewPayment(
          branch: branch.id,
          customer: true,
        ),
        Task.payment: FinanceRoutes.openNewPayment(
          branch: branch.id,
          customer: false,
        ),
      },
      if (warehouses.isNotEmpty &&
          access.canOperate(inventory.transfer) &&
          registered(InventoryRoutes.newTransfer))
        Task.transfer: InventoryRoutes.newTransfer.path,
      if (access.can(PosRoutes.historyRead) && registered(PosRoutes.history))
        Task.shifts: PosRoutes.history.path,
      if (access.can(ReportsRoutes.read) && registered(ReportsRoutes.center))
        Task.reports: ReportsRoutes.center.path,
      if (access.can(AccountingRoutes.journalRead) &&
          registered(AccountingRoutes.journal))
        Task.journal: AccountingRoutes.journal.path,
      if (access.can(Permissions.settings.manage) &&
          registered(SystemSettingsRoutes.settings))
        Task.settings: SystemSettingsRoutes.settings.path,
    },
  );
}
