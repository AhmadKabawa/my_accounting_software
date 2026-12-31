import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_keys.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/sales_portal_routes.dart';
import 'package:accounting_software/app/features/admin/audit/presentation/audit_keys.dart';
import 'package:accounting_software/app/features/finance/cash_counts/presentation/cash_keys.dart';
import 'package:accounting_software/app/features/admin/presentation/admin_keys.dart';
import 'package:accounting_software/app/features/admin/presentation/routing/admin_routes.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/reports/presentation/routing/reports_routes.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/features/accounting/presentation/routing/accounting_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/stock_transfer.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_keys.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/routing/reorder_routes.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_access.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_keys.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_keys.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_page.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_keys.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_page.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/localization/stock_report_keys.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart'
    show Permissions;
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_permissions.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_keys.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee_access.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/localization/org_pos_keys.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

/// One place the shell can go to: what to show ([item], the model shared by
/// the bottom bar, the rail and the sidebar), which `StatefulShellBranch` it
/// opens ([branchIndex]) and, optionally, the permission needed to see it.
class AppDestination {
  final NavBarItem item;

  /// Index of the branch in `StatefulShellRoute` (`app_go_router.dart`).
  /// Navigation uses this, never the position in the filtered list.
  final int branchIndex;

  /// Other branches holding pages listed under this destination.
  final Set<int> extraBranches;

  /// null = visible to everyone.
  final Permission? permission;

  /// Child visibility follows the existing read contracts, independently of
  /// whether the user can perform mutations on the page.
  final Map<String, Permission> childPermissions;
  final Set<String> branchReadablePaths;

  /// False for pages reached elsewhere (the profile is in the user menu).
  final bool showInNavigation;

  /// The child the primary branch opens at. When the user cannot see it, the
  /// destination opens its first visible child instead.
  final String? branchRootChild;

  /// True when the primary branch belongs to another destination.
  final bool opensFirstChild;

  const AppDestination({
    required this.item,
    required this.branchIndex,
    this.extraBranches = const {},
    this.permission,
    this.childPermissions = const {},
    this.branchReadablePaths = const {},
    this.showInNavigation = true,
    this.branchRootChild,
    this.opensFirstChild = false,
  });

  Set<int> get branches => {branchIndex, ...extraBranches};

  /// The path to open instead of the primary branch, or null.
  String? get landingPath {
    final children = item.children;
    if (children.isEmpty) return null;
    final rootHidden =
        branchRootChild != null &&
        !children.any((child) => child.path == branchRootChild);
    return opensFirstChild || rootHidden ? children.first.path : null;
  }
}

/// The shell's destinations, defined once and listed in sidebar order. A
/// destination opens `branchIndex`; a section that gathers pages of several
/// router branches names the others in `extraBranches`, so URLs and routes do
/// not depend on how the menu is grouped. Every branch needs an owner
/// (`AppShell` asserts this in debug).
final appDestinations = List<AppDestination>.unmodifiable([
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.home,
      activeIcon: AppIcons.homeActive,
      label: NavKeys.home,
    ),
    branchIndex: 0,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.posRegister,
      label: PosKeys.title,
      showOverview: false,
      children: [
        NavBarChild(
          label: NavKeys.cashier,
          icon: AppIcons.cashierCheckout,
          path: PosRoutes.home.path,
          exact: true,
          alsoActiveFor: [PosRoutes.sale.path, '/pos/shift-expenses'],
        ),
        NavBarChild(
          label: PosKeys.shiftHistory,
          icon: AppIcons.shiftHistory,
          path: PosRoutes.history.path,
        ),
      ],
    ),
    branchIndex: 10,
    branchRootChild: PosRoutes.home.path,
    permission: PosRoutes.historyRead,
    childPermissions: {
      PosRoutes.home.path: const Permission('pos.session|pos.manage'),
      PosRoutes.history.path: PosRoutes.historyRead,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.sale,
      label: SalesKeys.sales,
      showOverview: false,
      children: [
        NavBarChild(
          label: NavKeys.salesInvoices,
          icon: AppIcons.salesInvoices,
          path: '/sales',
        ),
        NavBarChild(
          label: PartyKeys.customers,
          icon: AppIcons.customers,
          path: '/parties/customers',
        ),
      ],
    ),
    branchIndex: 11,
    extraBranches: {3},
    branchRootChild: '/sales',
    childPermissions: {
      '/sales': SalesRoutes.view,
      '/parties/customers': Permission('parties.view'),
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.purchase,
      label: NavKeys.purchasing,
      showOverview: false,
      children: [
        NavBarChild(
          label: PurchasingInvoiceKeys.title,
          icon: AppIcons.purchaseInvoices,
          path: '/purchasing/invoices',
        ),
        NavBarChild(
          label: ReturnKeys.title,
          icon: AppIcons.purchaseReturns,
          path: ReturnsRoutes.list.path,
        ),
        NavBarChild(
          label: PartyKeys.suppliers,
          icon: AppIcons.suppliers,
          path: '/parties/suppliers',
        ),
      ],
    ),
    branchIndex: 4,
    extraBranches: {3},
    branchRootChild: '/purchasing/invoices',
    childPermissions: {
      '/purchasing/invoices': PurchaseInvoiceAccess.viewPermission,
      ReturnsRoutes.list.path: ReturnsRoutes.read,
      '/parties/suppliers': Permission('parties.view'),
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.productsPricing,
      label: NavKeys.productsPricing,
      showOverview: false,
      children: [
        NavBarChild(
          group: NavKeys.groupProducts,
          label: ProductsKeys.title,
          icon: AppIcons.products,
          path: '/catalog/products',
        ),
        NavBarChild(
          group: NavKeys.groupProducts,
          label: NavKeys.masterData,
          icon: AppIcons.masterData,
          path: '/catalog',
          exact: true,
          alsoActiveFor: [
            '/catalog/brands',
            '/catalog/categories',
            '/catalog/product-types',
            '/catalog/units',
            '/catalog/attributes',
            '/catalog/option-sets',
            '/catalog/size-systems',
            '/catalog/colors',
            '/catalog/materials',
            '/catalog/fabric-types',
            '/catalog/tags',
            '/catalog/care-instructions',
            '/catalog/seasons',
            '/catalog/collections',
            '/catalog/sports',
            '/catalog/genders',
            '/catalog/age-groups',
            '/catalog/countries',
          ],
        ),
        NavBarChild(
          group: NavKeys.groupPricing,
          label: PricingKeys.titleLists,
          icon: AppIcons.priceLists,
          path: '/pricing/price-lists',
        ),
        NavBarChild(
          group: NavKeys.groupPricing,
          label: PricingKeys.titleRules,
          icon: AppIcons.priceRules,
          path: '/pricing/price-rules',
        ),
        NavBarChild(
          group: NavKeys.groupPricing,
          label: CostsKeys.title,
          icon: AppIcons.costs,
          path: '/pricing/costs',
        ),
        NavBarChild(
          group: NavKeys.groupPricing,
          label: PricingKeys.titleAlerts,
          icon: AppIcons.priceAlerts,
          path: '/pricing/alerts',
        ),
      ],
    ),
    branchIndex: 1,
    extraBranches: {2},
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.warehouses,
      label: NavKeys.inventory,
      showOverview: false,
      children: [
        NavBarChild(
          label: StockReportKeys.overview,
          icon: AppIcons.warehouses,
          path: InventoryRoutes.overview.path,
        ),
        NavBarChild(
          label: InventoryKeys.title,
          icon: AppIcons.stockBalances,
          path: '/inventory/balances',
        ),
        NavBarChild(
          label: TransferKeys.title,
          icon: AppIcons.stockTransfers,
          path: '/inventory/transfers',
        ),
        NavBarChild(
          label: DamagedKeys.title,
          icon: AppIcons.damagedStock,
          path: InventoryRoutes.damaged.path,
        ),
        NavBarChild(
          label: CountKeys.title,
          icon: AppIcons.stockCounts,
          path: '/inventory/adjustments',
        ),
        NavBarChild(
          label: ReorderKeys.title,
          icon: AppIcons.reorderLevels,
          path: ReorderRoutes.list.path,
        ),
      ],
    ),
    branchIndex: 9,
    branchRootChild: InventoryRoutes.overview.path,
    permission: Permission(
      'inventory.view|inventory.adjust|accounting.view|inventory.transfer|inventory.transfer.approve|reports.view',
    ),
    childPermissions: {
      InventoryRoutes.overview.path: InventoryScope.read,
      '/inventory/balances': InventoryScope.read,
      InventoryRoutes.damaged.path: InventoryScope.read,
      '/inventory/adjustments': CountScope.read,
      ReorderRoutes.list.path: ReorderScope.read,
      '/inventory/transfers': TransferScope.read,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.cash,
      label: NavKeys.finance,
      children: [
        NavBarChild(
          group: NavKeys.groupCash,
          label: FinancialAccountKeys.accounts,
          icon: AppIcons.financialAccounts,
          path: '/finance/accounts',
        ),
        NavBarChild(
          group: NavKeys.groupCash,
          label: CashboxKeys.cashboxes,
          icon: AppIcons.cashboxes,
          path: '/finance/cashboxes',
        ),
        NavBarChild(
          group: NavKeys.groupCash,
          label: BankKeys.banks,
          icon: AppIcons.banks,
          path: BanksRoutes.banks.path,
        ),
        NavBarChild(
          group: NavKeys.groupCash,
          label: CurrenciesKeys.title,
          icon: AppIcons.currencies,
          path: '/finance/currencies',
        ),
        NavBarChild(
          group: NavKeys.groupCash,
          label: ExchangeRatesKeys.title,
          icon: AppIcons.exchangeRates,
          path: '/finance/exchange-rates',
        ),
        NavBarChild(
          group: NavKeys.groupPartyBalances,
          label: OwnerKeys.title,
          icon: AppIcons.person,
          path: '/parties/owners',
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: MoneyTransferKeys.title,
          icon: AppIcons.moneyTransfers,
          path: '/finance/transfers',
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: PaymentVoucherKeys.title,
          icon: AppIcons.payment,
          path: '/finance/payments',
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: ExpenseKeys.title,
          icon: AppIcons.expenses,
          path: '/finance/expenses',
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: ExpenseReviewKeys.title,
          icon: AppIcons.expenseReview,
          path: '/finance/expenses/review',
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: PayrollKeys.title,
          icon: AppIcons.payroll,
          path: FinanceRoutes.payroll.path,
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: DeferredExpenseKeys.title,
          icon: AppIcons.deferredExpenses,
          path: FinanceRoutes.deferredExpenses.path,
        ),
        NavBarChild(
          group: NavKeys.groupOperations,
          label: FinanceMasterKeys.title,
          icon: AppIcons.reasons,
          path: '/finance/categories-reasons',
        ),
        NavBarChild(
          group: NavKeys.groupPartyBalances,
          label: BalanceKeys.title,
          icon: AppIcons.partyBalances,
          path: '/finance/balances',
        ),
        NavBarChild(
          group: NavKeys.groupPartyBalances,
          label: CashCountKeys.title,
          icon: AppIcons.check,
          path: FinanceRoutes.cashCounts.path,
        ),
        NavBarChild(
          group: NavKeys.groupPartyBalances,
          label: AdjustmentKeys.title,
          icon: AppIcons.balanceAdjustments,
          path: FinanceRoutes.balanceAdjustments.path,
        ),
      ],
    ),
    branchIndex: 5,
    extraBranches: {3},
    childPermissions: {
      '/finance/accounts': FinancePermissions.financialRead,
      '/finance/cashboxes': FinancePermissions.financialRead,
      '/parties/owners': OwnerAccess.read,
      '/finance/transfers': TransferAccess.read,
      BanksRoutes.banks.path: BankAccess.readDirectory,
      '/finance/payments': const Permission('finance.payments'),
      '/finance/balances': BalanceScope.readPermission,
      FinanceRoutes.cashCounts.path: Permissions.reconcile.cash,
      FinanceRoutes.balanceAdjustments.path: AdjustmentAccess.read,
      '/finance/expenses': ExpenseAccess.read,
      '/finance/expenses/review': ExpenseReviewAccess.read,
      FinanceRoutes.deferredExpenses.path: DeferredExpensePage.read,
      FinanceRoutes.payroll.path: PayrollPage.read,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.accounting,
      label: NavKeys.accounting,
      showOverview: false,
      children: [
        NavBarChild(
          label: AccountingRoutes.chartTitle,
          icon: AppIcons.chartOfAccounts,
          path: AccountingRoutes.chart.path,
        ),
        NavBarChild(
          label: AccountingRoutes.mappingTitle,
          icon: AppIcons.accountMapping,
          path: AccountingRoutes.mapping.path,
        ),
        NavBarChild(
          label: AccountingRoutes.journalTitle,
          icon: AppIcons.journal,
          path: AccountingRoutes.journal.path,
        ),
        NavBarChild(
          label: AccountingRoutes.periodsTitle,
          icon: AppIcons.periods,
          path: AccountingRoutes.periods.path,
        ),
        NavBarChild(
          label: RevaluationKeys.title,
          icon: AppIcons.revaluation,
          path: FinanceRoutes.revaluation.path,
        ),
        NavBarChild(
          label: ReportsRoutes.title,
          icon: AppIcons.reports,
          path: ReportsRoutes.center.path,
        ),
      ],
    ),
    branchIndex: 5,
    opensFirstChild: true,
    childPermissions: {
      AccountingRoutes.chart.path: AccountingRoutes.read,
      AccountingRoutes.mapping.path: AccountingRoutes.read,
      AccountingRoutes.journal.path: AccountingRoutes.journalRead,
      AccountingRoutes.periods.path: AccountingRoutes.periodRead,
      FinanceRoutes.revaluation.path: RevaluationPage.read,
      ReportsRoutes.center.path: ReportsRoutes.read,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.settings,
      label: NavKeys.settings,
      showOverview: false,
      children: [
        NavBarChild(
          group: NavKeys.groupCompany,
          label: OrgKeys.title,
          icon: AppIcons.branches,
          path: OrgRoutes.managementPath,
        ),
        NavBarChild(
          group: NavKeys.groupCompany,
          label: OrgPosKeys.title,
          icon: AppIcons.posTerminals,
          path: OrgRoutes.posTerminals.path,
        ),
        NavBarChild(
          group: NavKeys.groupCompany,
          label: EmployeeKeys.title,
          icon: AppIcons.employees,
          path: '/org/employees',
        ),
        NavBarChild(
          group: NavKeys.groupSystem,
          label: AuditKeys.title,
          icon: AppIcons.checklist,
          path: AdminRoutes.audit.path,
        ),
        NavBarChild(
          group: NavKeys.groupSystem,
          label: AdminKeys.users,
          icon: AppIcons.userAccounts,
          path: AdminRoutes.users.path,
        ),
        NavBarChild(
          group: NavKeys.groupSystem,
          label: AdminKeys.roles,
          icon: AppIcons.lock,
          path: AdminRoutes.roles.path,
        ),
        NavBarChild(
          group: NavKeys.groupSystem,
          label: SystemSettingsKeys.title,
          icon: AppIcons.systemSettings,
          path: '/settings/system',
        ),
        NavBarChild(
          group: NavKeys.groupSystem,
          label: PrintTemplateKeys.templates,
          icon: AppIcons.printTemplates,
          path: '/settings/printing/templates',
        ),
        NavBarChild(
          group: NavKeys.groupSystem,
          label: PrintTemplateKeys.settings,
          icon: AppIcons.printer,
          path: '/settings/printing',
        ),
      ],
    ),
    branchIndex: 7,
    extraBranches: {6},
    branchRootChild: '/settings/system',
    childPermissions: {
      OrgRoutes.employees.path: EmployeeAccess.read,
      AdminRoutes.audit.path: Permissions.audit.view,
      AdminRoutes.users.path: AdminRoutes.permission,
      AdminRoutes.roles.path: AdminRoutes.permission,
      OrgRoutes.posTerminals.path: const Permission('pos.manage|users.manage'),
      OrgRoutes.managementPath: Permission(
        'org.manage|warehouse.central.access',
      ),
      '/settings/printing/templates': Permission('print.templates.manage'),
    },
    branchReadablePaths: {OrgRoutes.managementPath},
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.scan,
      label: PortalKeys.title,
    ),
    branchIndex: 12,
    permission: PortalRoutes.access,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.profile,
      activeIcon: AppIcons.profileActive,
      label: NavKeys.person,
    ),
    branchIndex: 8,
    showInNavigation: false,
  ),
]);

/// Filters shell destinations and their restricted children. Branch visibility
/// comes from AccessSnapshot, not a fabricated permission code.
List<AppDestination> filterDestinations(
  List<AppDestination> destinations,
  bool Function(Permission permission) can, {
  bool hasBranchRead = false,
}) => [
  for (final destination in destinations)
    if (destination.permission == null || can(destination.permission!))
      if (_filterChildren(destination, can, hasBranchRead) case final filtered
          when destination.item.children.isEmpty ||
              filtered.item.children.isNotEmpty)
        filtered,
];

AppDestination _filterChildren(
  AppDestination destination,
  bool Function(Permission) can,
  bool hasBranchRead,
) {
  if (destination.childPermissions.isEmpty) return destination;
  final item = destination.item;
  return AppDestination(
    branchIndex: destination.branchIndex,
    extraBranches: destination.extraBranches,
    showInNavigation: destination.showInNavigation,
    branchRootChild: destination.branchRootChild,
    opensFirstChild: destination.opensFirstChild,
    permission: destination.permission,
    childPermissions: destination.childPermissions,
    branchReadablePaths: destination.branchReadablePaths,
    item: NavBarItem.icons(
      icon: item.icon,
      activeIcon: item.activeIcon,
      label: item.label,
      onTap: item.onTap,
      showOverview: item.showOverview,
      children: [
        for (final child in item.children)
          if (destination.childPermissions[child.path] == null ||
              can(destination.childPermissions[child.path]!) ||
              (hasBranchRead &&
                  destination.branchReadablePaths.contains(child.path)))
            child,
      ],
    ),
  );
}
