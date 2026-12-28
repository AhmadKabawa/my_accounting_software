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
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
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
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/localization/tags_keys.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/localization/sports_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/localization/units_keys.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/localization/option_sets_keys.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/localization/genders_keys.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/localization/age_groups_keys.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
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

  /// null = visible to everyone.
  final Permission? permission;

  /// Child visibility follows the existing read contracts, independently of
  /// whether the user can perform mutations on the page.
  final Map<String, Permission> childPermissions;
  final Set<String> branchReadablePaths;

  const AppDestination({
    required this.item,
    required this.branchIndex,
    this.permission,
    this.childPermissions = const {},
    this.branchReadablePaths = const {},
  });
}

/// The shell's destinations, defined once. Keep it equal to the branches of
/// the shell route (`AppShell` asserts this in debug). A new module is one
/// line here plus its branch in the router.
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
      icon: AppIcons.catalog,
      activeIcon: AppIcons.catalog,
      label: NavKeys.catalog,
      // Sidebar-only sub-entries; the hub itself is the parent item. They sit
      // under the same three headings as the catalog hub page
      // (`catalog_hub_areas.dart`). Nothing is hidden: the headings only
      // organize the list.
      children: [
        // ── Product definition ──
        NavBarChild(
          group: CatalogHubKeys.groupProductDefinition,
          label: BrandsKeys.title,
          icon: AppIcons.brands,
          path: '/catalog/brands',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProductDefinition,
          label: ProductsKeys.title,
          icon: AppIcons.products,
          path: '/catalog/products',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProductDefinition,
          label: CategoriesKeys.title,
          icon: AppIcons.categories,
          path: '/catalog/categories',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProductDefinition,
          label: ProductTypesKeys.title,
          icon: AppIcons.productTypes,
          path: '/catalog/product-types',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProductDefinition,
          label: UnitsKeys.title,
          icon: AppIcons.units,
          path: '/catalog/units',
        ),
        // ── Properties and specifications ──
        NavBarChild(
          group: CatalogHubKeys.groupProperties,
          label: AttributesKeys.title,
          icon: AppIcons.attributes,
          path: '/catalog/attributes',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProperties,
          label: OptionSetsKeys.title,
          icon: AppIcons.optionSets,
          path: '/catalog/option-sets',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProperties,
          label: SizeSystemsKeys.systemsTitle,
          icon: AppIcons.sizeSystems,
          path: '/catalog/size-systems',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProperties,
          label: ColorsKeys.title,
          icon: AppIcons.colors,
          path: '/catalog/colors',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProperties,
          label: CatalogHubKeys.materialsTitle,
          icon: AppIcons.materials,
          path: '/catalog/materials',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupProperties,
          label: CatalogHubKeys.fabricTypesTitle,
          icon: AppIcons.fabricTypes,
          path: '/catalog/fabric-types',
        ),
        // ── Descriptive classification ──
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: TagsKeys.title,
          icon: AppIcons.tags,
          path: '/catalog/tags',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: CatalogHubKeys.careInstructionsTitle,
          icon: AppIcons.careInstructions,
          path: '/catalog/care-instructions',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: SeasonsKeys.title,
          icon: AppIcons.seasons,
          path: '/catalog/seasons',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: CollectionsKeys.title,
          icon: AppIcons.collections,
          path: '/catalog/collections',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: SportsKeys.title,
          icon: AppIcons.sports,
          path: '/catalog/sports',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: GendersKeys.title,
          icon: AppIcons.genders,
          path: '/catalog/genders',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: AgeGroupsKeys.title,
          icon: AppIcons.ageGroups,
          path: '/catalog/age-groups',
        ),
        NavBarChild(
          group: CatalogHubKeys.groupClassification,
          label: CountriesKeys.title,
          icon: AppIcons.countries,
          path: '/catalog/countries',
        ),
      ],
    ),
    branchIndex: 1,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.sale,
      activeIcon: AppIcons.sale,
      label: PricingKeys.title,
      children: [
        NavBarChild(
          group: PricingKeys.overviewGroup,
          label: PricingKeys.titleLists,
          icon: AppIcons.cash,
          path: '/pricing/price-lists',
        ),
        NavBarChild(
          group: PricingKeys.overviewGroup,
          label: PricingKeys.titleRules,
          icon: AppIcons.trendUp,
          path: '/pricing/price-rules',
        ),
        NavBarChild(
          group: PricingKeys.costsGroup,
          label: CostsKeys.title,
          icon: AppIcons.cash,
          path: '/pricing/costs',
        ),
        NavBarChild(
          group: PricingKeys.costsGroup,
          label: CostsKeys.historyTitle,
          icon: AppIcons.cash,
          path: '/pricing/costs/history',
        ),
        NavBarChild(
          group: PricingKeys.alertsGroup,
          label: PricingKeys.titleAlerts,
          icon: AppIcons.warning,
          path: '/pricing/alerts',
        ),
      ],
    ),
    branchIndex: 2,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.customers,
      label: NavKeys.parties,
      children: [
        NavBarChild(
          group: PartyKeys.overviewGroup,
          label: PartyKeys.customers,
          icon: AppIcons.customers,
          path: '/parties/customers',
        ),
        NavBarChild(
          group: PartyKeys.overviewGroup,
          label: PartyKeys.suppliers,
          icon: AppIcons.person,
          path: '/parties/suppliers',
        ),
      ],
    ),
    branchIndex: 3,
    permission: Permission('parties.view'),
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.purchase,
      label: NavKeys.purchasing,
      children: [
        NavBarChild(
          group: PurchasingInvoiceKeys.overviewGroup,
          label: PurchasingInvoiceKeys.title,
          icon: AppIcons.purchase,
          path: '/purchasing/invoices',
        ),
        NavBarChild(
          group: PurchasingInvoiceKeys.overviewGroup, label: ReturnKeys.title,
          icon: AppIcons.purchase, path: ReturnsRoutes.list.path,
        ),
      ],
    ),
    branchIndex: 4,
    permission: Permission.anyOf([PurchaseInvoiceAccess.viewPermission, ReturnsRoutes.read]),
    childPermissions: {
      '/purchasing/invoices': PurchaseInvoiceAccess.viewPermission,
      ReturnsRoutes.list.path: ReturnsRoutes.read,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.cash,
      label: NavKeys.finance,
      children: [
        NavBarChild(
          group: FinanceKeys.group,
          label: FinancialAccountKeys.accounts,
          icon: AppIcons.payment,
          path: '/finance/accounts',
        ),
        NavBarChild(
          group: FinanceKeys.group,
          label: CashboxKeys.cashboxes,
          icon: AppIcons.cash,
          path: '/finance/cashboxes',
        ),
        NavBarChild(
          group: FinanceKeys.group,
          label: BankKeys.banks,
          icon: AppIcons.cash,
          path: '/finance/banks',
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: PaymentVoucherKeys.title,
          icon: AppIcons.payment,
          path: '/finance/payments',
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: ExpenseKeys.title,
          icon: AppIcons.payment,
          path: '/finance/expenses',
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: ExpenseReviewKeys.title,
          icon: AppIcons.checklist,
          path: '/finance/expenses/review',
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: PayrollKeys.title,
          icon: AppIcons.payment,
          path: FinanceRoutes.payroll.path,
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: DeferredExpenseKeys.title,
          icon: AppIcons.payment,
          path: FinanceRoutes.deferredExpenses.path,
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: RevaluationKeys.title,
          icon: AppIcons.attributes,
          path: FinanceRoutes.revaluation.path,
        ),
        NavBarChild(
          group: FinanceKeys.groupAccounting,
          label: FinanceMasterKeys.title,
          icon: AppIcons.attributes,
          path: '/finance/categories-reasons',
        ),
        NavBarChild(
          group: AccountingRoutes.title,
          label: AccountingRoutes.chartTitle,
          icon: AppIcons.attributes,
          path: AccountingRoutes.chart.path,
        ),
        NavBarChild(
          group: AccountingRoutes.title,
          label: AccountingRoutes.mappingTitle,
          icon: AppIcons.checklist,
          path: AccountingRoutes.mapping.path,
        ),
        NavBarChild(
          group: AccountingRoutes.title,
          label: AccountingRoutes.journalTitle,
          icon: AppIcons.checklist,
          path: AccountingRoutes.journal.path,
        ),
        NavBarChild(
          group: AccountingRoutes.title,
          label: AccountingRoutes.periodsTitle,
          icon: AppIcons.attributes,
          path: AccountingRoutes.periods.path,
        ),
        NavBarChild(
          group: FinanceKeys.groupBalances,
          label: BalanceKeys.title,
          icon: AppIcons.payment,
          path: '/finance/balances',
        ),
        NavBarChild(
          group: FinanceKeys.groupBalances,
          label: AdjustmentKeys.title,
          icon: AppIcons.payment,
          path: FinanceRoutes.balanceAdjustments.path,
        ),
      ],
    ),
    branchIndex: 5,
    childPermissions: {
      AccountingRoutes.chart.path: AccountingRoutes.read,
      AccountingRoutes.mapping.path: AccountingRoutes.read,
      AccountingRoutes.journal.path: AccountingRoutes.journalRead,
      AccountingRoutes.periods.path: AccountingRoutes.periodRead,
      '/finance/accounts': FinancePermissions.financialRead,
      '/finance/cashboxes': FinancePermissions.financialRead,
      '/finance/payments': const Permission('finance.payments'),
      '/finance/balances': BalanceScope.readPermission,
      FinanceRoutes.balanceAdjustments.path: AdjustmentAccess.read,
      '/finance/expenses': ExpenseAccess.read,
      '/finance/expenses/review': ExpenseReviewAccess.read,
      FinanceRoutes.deferredExpenses.path: DeferredExpensePage.read,
      FinanceRoutes.revaluation.path: RevaluationPage.read,
      FinanceRoutes.payroll.path: PayrollPage.read,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.warehouses,
      label: NavKeys.organization,
      children: [
        NavBarChild(
          group: OrgKeys.overviewGroup,
          label: OrgKeys.title,
          icon: AppIcons.warehouses,
          path: OrgRoutes.managementPath,
        ),
        NavBarChild(
          group: OrgKeys.overviewGroup,
          label: OrgPosKeys.title,
          icon: AppIcons.cash,
          path: OrgRoutes.posTerminals.path,
        ),
        NavBarChild(
          group: OrgKeys.overviewGroup,
          label: EmployeeKeys.title,
          icon: AppIcons.person,
          path: '/org/employees',
        ),
        NavBarChild(
          group: OrgKeys.currenciesGroup,
          label: CurrenciesKeys.title,
          icon: AppIcons.cash,
          path: '/finance/currencies',
        ),
        NavBarChild(
          group: OrgKeys.currenciesGroup,
          label: ExchangeRatesKeys.title,
          icon: AppIcons.trendUp,
          path: '/finance/exchange-rates',
        ),
      ],
    ),
    branchIndex: 6,
    childPermissions: {
      OrgRoutes.employees.path: EmployeeAccess.read,
      OrgRoutes.posTerminals.path: Permissions.pos.manage,
      OrgRoutes.managementPath: Permission(
        'org.manage|warehouse.central.access',
      ),
    },
    branchReadablePaths: {OrgRoutes.managementPath},
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.attributes,
      label: NavKeys.administration,
      children: [
        NavBarChild(
          group: SystemSettingsKeys.overviewGroup,
          label: SystemSettingsKeys.title,
          icon: AppIcons.attributes,
          path: '/settings/system',
        ),
        NavBarChild(
          group: SystemSettingsKeys.printingGroup,
          label: PrintTemplateKeys.templates,
          icon: AppIcons.attributes,
          path: '/settings/printing/templates',
        ),
        NavBarChild(
          group: SystemSettingsKeys.printingGroup,
          label: PrintTemplateKeys.settings,
          icon: AppIcons.attributes,
          path: '/settings/printing',
        ),
      ],
    ),
    branchIndex: 7,
    childPermissions: {
      '/settings/printing/templates': Permission('print.templates.manage'),
    },
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.profile,
      activeIcon: AppIcons.profileActive,
      label: NavKeys.person,
    ),
    branchIndex: 8,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.warehouses,
      label: NavKeys.inventory,
      children: [
        NavBarChild(
          group: NavKeys.inventory,
          label: InventoryKeys.title,
          icon: AppIcons.warehouses,
          path: '/inventory/balances',
        ),
        NavBarChild(
          group: NavKeys.inventory, label: DamagedKeys.title,
          icon: AppIcons.warehouses, path: InventoryRoutes.damaged.path,
        ),
        NavBarChild(
          group: NavKeys.inventory,
          label: CountKeys.title,
          icon: AppIcons.checklist,
          path: '/inventory/adjustments',
        ),
        NavBarChild(
          group: NavKeys.inventory,
          label: ReorderKeys.title,
          icon: AppIcons.products,
          path: ReorderRoutes.list.path,
        ),
        NavBarChild(
          group: NavKeys.inventory,
          label: TransferKeys.title,
          icon: AppIcons.warehouses,
          path: '/inventory/transfers',
        ),
      ],
    ),
    branchIndex: 9,
    permission: Permission(
      'inventory.view|inventory.adjust|accounting.view|inventory.transfer|inventory.transfer.approve|reports.view',
    ),
    childPermissions: {
      '/inventory/balances': InventoryScope.read,
      InventoryRoutes.damaged.path: InventoryScope.read,
      '/inventory/adjustments': CountScope.read,
      ReorderRoutes.list.path: ReorderScope.read,
      '/inventory/transfers': TransferScope.read,
    },
  ),
  AppDestination(
    item: NavBarItem.icons(icon: AppIcons.cash, label: PosKeys.title),
    branchIndex: 10,
    permission: PosRoutes.historyRead,
  ),
  AppDestination(
    item: NavBarItem.icons(icon: AppIcons.sale, label: SalesKeys.sales),
    branchIndex: 11,
    permission: SalesRoutes.view,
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
      _filterChildren(destination, can, hasBranchRead),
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
    permission: destination.permission,
    childPermissions: destination.childPermissions,
    branchReadablePaths: destination.branchReadablePaths,
    item: NavBarItem.icons(
      icon: item.icon,
      activeIcon: item.activeIcon,
      label: item.label,
      onTap: item.onTap,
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
