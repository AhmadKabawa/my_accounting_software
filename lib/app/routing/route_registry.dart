import 'package:accounting_software/app/features/sales_portal/presentation/routing/portal_cart_routes.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/sales_portal_routes.dart';
import 'package:accounting_software/app/features/admin/presentation/routing/admin_routes.dart';
import 'package:accounting_software/app/features/reports/presentation/routing/reports_routes.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:accounting_software/app/features/accounting/presentation/routing/accounting_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/routing/reorder_routes.dart';
import 'package:accounting_software/app/features/print_templates/presentation/routing/print_templates_routes.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/auth/presentation/routing/auth_routes.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/on_boarding/presentation/routing/on_boarding_routes.dart';
import 'package:accounting_software/app/features/profile/presentation/routing/profile_routes.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/routing/brands_routes.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/routing/colors_routes.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/routing/sports_routes.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/routing/genders_routes.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/routing/age_groups_routes.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/routing/tags_routes.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/routing/categories_routes.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/routing/units_routes.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/routing/option_sets_routes.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/routing/attributes_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/routing/product_types_routes.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/routing/materials_routes.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/routing/fabric_types_routes.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/routing/care_instructions_routes.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/routing/seasons_routes.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/routing/collections_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/features/splash/presentation/routing/splash_routes.dart';

import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';

/// Build stable feature destinations for route discovery. Disabled
/// features are absent from the registry, not merely hidden in the UI.
List<RouteItem> buildRouteRegistry({
  bool signupEnabled = AppConfig.signupEnabled,
  bool forgotPasswordEnabled = AppConfig.forgotPasswordEnabled,
  bool onboardingEnabled = AppConfig.onboardingEnabled,
}) => [
  ...SplashRoutes.all,
  ...AccessRoutes.all,
  ...OnBoardingRoutes.all(enabled: onboardingEnabled),
  AuthRoutes.login,
  AuthRoutes.changePassword,
  AuthRoutes.selectBranch,
  if (signupEnabled) AuthRoutes.register,
  if (forgotPasswordEnabled) ...[
    AuthRoutes.forgotPassword,
    AuthRoutes.resetPassword,
  ],
  ...HomeRoutes.all,
  ...ProfileRoutes.all,
  ...PrintRoutes.all,
  ...CatalogRoutes.all,
  ...BrandsRoutes.all,
  ...ProductsRoutes.all,
  ...ColorsRoutes.all,
  ...CategoriesRoutes.all,
  ...TagsRoutes.all,
  ...SportsRoutes.all,
  ...GendersRoutes.all,
  ...AgeGroupsRoutes.all,
  ...ProductTypesRoutes.all,
  ...MaterialsRoutes.all,
  ...FabricTypesRoutes.all,
  ...CareInstructionsRoutes.all,
  ...SeasonsRoutes.all,
  ...CollectionsRoutes.all,
  FinanceRoutes.overview,
  FinanceRoutes.cashCounts,
  FinanceRoutes.openingBalances,
  ...AccountingRoutes.all,
  FinanceRoutes.deferredExpenses,
  FinanceRoutes.expenses,
  FinanceRoutes.expenseDetail,
  FinanceRoutes.expenseReview,
  FinanceRoutes.revaluation,
  FinanceRoutes.transfers,
  FinanceRoutes.payments,
  FinanceRoutes.statement,
  FinanceRoutes.balanceAdjustments,
  FinanceRoutes.adjustmentDetail,
  FinanceRoutes.newPayment,
  FinanceRoutes.paymentDetail,
  FinanceRoutes.payroll,
  ...CurrenciesRoutes.all,
  ...ExchangeRatesRoutes.all,
  ...PricingRoutes.all,
  ...UnitsRoutes.all,
  ...OptionSetsRoutes.all,
  ...AttributesRoutes.all,
  ...SizeSystemsRoutes.all,
  ...SystemSettingsRoutes.all,
  ...AdminRoutes.all,
  ...OrgRoutes.all,
  OrgRoutes.employees,
  ...PartiesRoutes.all,
  ...BanksRoutes.all,
  ...CashboxesRoutes.all,
  ...FinancialAccountsRoutes.all,
  ...FinanceMasterRoutes.all,
  BalancesRoutes.balances,
  ...PurchaseInvoicesRoutes.all,
  ReturnsRoutes.list,
  InventoryRoutes.overview,
  InventoryRoutes.damaged,
  InventoryRoutes.balances,
  InventoryRoutes.adjustments,
  InventoryRoutes.transfers,
  ReorderRoutes.list,
  PortalRoutes.catalog,
  PosRoutes.home,
  SalesRoutes.list,
  ReportsRoutes.center,
];

/// Every GoRouter destination, including dynamic detail paths that are not
/// home-dashboard destinations.
List<RouteItem> buildRegisteredRouteRegistry({
  bool signupEnabled = AppConfig.signupEnabled,
  bool forgotPasswordEnabled = AppConfig.forgotPasswordEnabled,
  bool onboardingEnabled = AppConfig.onboardingEnabled,
}) => [
  ...buildRouteRegistry(
    signupEnabled: signupEnabled,
    forgotPasswordEnabled: forgotPasswordEnabled,
    onboardingEnabled: onboardingEnabled,
  ),
  ProductsRoutes.newProduct,
  ProductsRoutes.productDetails,
  ProductsRoutes.productTask,
  ProductsRoutes.productQuickSetup,
  ProductTypesRoutes.productTypeDetails,
  SizeSystemsRoutes.groupsRoute,
  SizeSystemsRoutes.sizesRoute,
  OrgRoutes.details,
  OrgRoutes.warehouses,
  OrgRoutes.central,
  ...PartiesRoutes.forms,
  FinanceRoutes.transferDetail,
  PurchaseInvoicesRoutes.create,
  PurchaseInvoicesRoutes.edit,
  PurchaseInvoicesRoutes.detail,
  ReturnsRoutes.create,
  ReturnsRoutes.detail,
  PrintRoutes.editor,
  InventoryRoutes.history,
  InventoryRoutes.newAdjustment,
  InventoryRoutes.adjustment,
  InventoryRoutes.newTransfer,
  InventoryRoutes.transfer,
  PortalRoutes.product,
  PortalRoutes.policy,
  PortalCartRoutes.cart,
  PortalCartRoutes.saved,
  PortalCartRoutes.orders,
  PosRoutes.sale,
  PosRoutes.shiftExpenses,
  PosRoutes.history,
  PosRoutes.historyDetail,
  SalesRoutes.returnDetail,
  SalesRoutes.returnInvoice,
  SalesRoutes.invoiceDetail,
];

/// Stable feature destinations (dynamic detail routes are excluded).
final List<RouteItem> allRoutes = buildRouteRegistry();

/// Complete route registry used by routing guards and classification.
final List<RouteItem> registeredRoutes = buildRegisteredRouteRegistry();
