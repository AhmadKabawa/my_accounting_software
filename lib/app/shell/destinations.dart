import 'package:accounting_software/app/core/access/permission.dart';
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
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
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

  const AppDestination({
    required this.item,
    required this.branchIndex,
    this.permission,
  });
}

/// The shell's destinations, defined once. Keep it equal to the branches of
/// the shell route (`AppShell` asserts this in debug). A new module is one
/// line here plus its branch in the router.
const appDestinations = [
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.home,
      activeIcon: AppIcons.homeActive,
      label: NavKeys.home,
      children: [
        NavBarChild(
          label: OrgKeys.title,
          icon: AppIcons.warehouses,
          path: OrgRoutes.managementPath,
        ),
      ],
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
      icon: AppIcons.cash,
      activeIcon: AppIcons.cash,
      label: FinanceKeys.title,
      children: [
        NavBarChild(
          group: FinanceKeys.group,
          label: CurrenciesKeys.title,
          icon: AppIcons.cash,
          path: '/finance/currencies',
        ),
        NavBarChild(
          group: FinanceKeys.group,
          label: ExchangeRatesKeys.title,
          icon: AppIcons.trendUp,
          path: '/finance/exchange-rates',
        ),
        NavBarChild(
          group: FinanceKeys.group,
          label: FinanceMasterKeys.title,
          icon: AppIcons.cash,
          path: '/finance/categories-reasons',
        ),
      ],
    ),
    branchIndex: 2,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.sale,
      activeIcon: AppIcons.sale,
      label: PricingKeys.title,
      children: [
        NavBarChild(
          group: PricingKeys.title,
          label: PricingKeys.titleLists,
          icon: AppIcons.cash,
          path: '/pricing/price-lists',
        ),
        NavBarChild(
          group: PricingKeys.title,
          label: PricingKeys.titleRules,
          icon: AppIcons.trendUp,
          path: '/pricing/price-rules',
        ),
        NavBarChild(
          group: PricingKeys.title,
          label: CostsKeys.title,
          icon: AppIcons.cash,
          path: '/pricing/costs',
        ),
        NavBarChild(
          group: PricingKeys.title,
          label: CostsKeys.historyTitle,
          icon: AppIcons.cash,
          path: '/pricing/costs/history',
        ),
        NavBarChild(
          group: PricingKeys.title,
          label: PricingKeys.titleAlerts,
          icon: AppIcons.warning,
          path: '/pricing/alerts',
        ),
      ],
    ),
    branchIndex: 3,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.profile,
      activeIcon: AppIcons.profileActive,
      label: NavKeys.person,
    ),
    branchIndex: 4,
  ),
  AppDestination(
    item: NavBarItem.icons(
      icon: AppIcons.purchase,
      activeIcon: AppIcons.purchase,
      label: PurchasingInvoiceKeys.title,
    ),
    branchIndex: 5,
    permission: PurchaseInvoiceAccess.viewPermission,
  ),
];

/// Filters shell destinations using the server-authoritative permission check.
List<AppDestination> filterDestinations(
  List<AppDestination> destinations,
  bool Function(Permission permission) can,
) => [
  for (final destination in destinations)
    if (destination.permission == null || can(destination.permission!))
      destination,
];
