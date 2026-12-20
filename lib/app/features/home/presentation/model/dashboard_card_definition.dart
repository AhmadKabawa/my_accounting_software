import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon_data.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

/// A dashboard destination is shown only when its permission is granted and
/// its route is part of the application's registered route catalogue.
class DashboardCardDefinition {
  const DashboardCardDefinition({
    required this.id,
    required this.titleKey,
    this.descriptionKey,
    required this.icon,
    required this.permission,
    required this.destination,
    this.allowBranchRead = false,
    this.allowAuthenticatedRead = false,
  });

  final String id;
  final AppKey titleKey;
  final AppKey? descriptionKey;
  final AppIconData icon;
  final Permission permission;
  final RouteItem destination;
  final bool allowBranchRead;
  final bool allowAuthenticatedRead;
}

/// Dashboard destinations are declared only when the feature route exists.
final dashboardCardDefinitions = <DashboardCardDefinition>[
  DashboardCardDefinition(
    id: 'financial-accounts', titleKey: HomeKeys.financialAccountsTitle,
    icon: AppIcons.cash, permission: Permission.anyOf([
      Permissions.finance.view, Permissions.finance.manage,
      Permissions.finance.payments, Permissions.accounting.view,
      Permissions.pos.session, Permissions.pos.manage,
      Permissions.reconcile.cash, Permissions.sales.post,
    ]),
    destination: FinancialAccountsRoutes.accounts,
  ),
  DashboardCardDefinition(
    id: 'cashboxes', titleKey: HomeKeys.cashboxesTitle,
    icon: AppIcons.cash, permission: Permission.anyOf([
      Permissions.finance.view, Permissions.finance.manage,
      Permissions.finance.payments, Permissions.accounting.view,
      Permissions.pos.session, Permissions.pos.manage,
      Permissions.reconcile.cash, Permissions.sales.post,
    ]),
    destination: CashboxesRoutes.cashboxes,
  ),
  DashboardCardDefinition(
    id: 'banks', titleKey: HomeKeys.banksTitle,
    icon: AppIcons.cash, permission: Permissions.finance.manage,
    destination: BanksRoutes.banks, allowAuthenticatedRead: true,
  ),
  DashboardCardDefinition(
    id: 'suppliers', titleKey: HomeKeys.suppliersTitle,
    icon: AppIcons.person, permission: Permissions.parties.view,
    destination: PartiesRoutes.suppliers,
  ),
  DashboardCardDefinition(
    id: 'customers', titleKey: HomeKeys.customersTitle,
    icon: AppIcons.customers, permission: Permissions.parties.view,
    destination: PartiesRoutes.customers,
  ),
  DashboardCardDefinition(
    id: 'organization',
    titleKey: HomeKeys.organizationTitle,
    descriptionKey: HomeKeys.organizationDescription,
    icon: AppIcons.warehouses,
    permission: Permissions.organization.manage,
    destination: OrgRoutes.management,
    allowBranchRead: true,
  ),
  DashboardCardDefinition(
    id: 'system-settings',
    titleKey: HomeKeys.systemSettingsTitle,
    descriptionKey: HomeKeys.systemSettingsDescription,
    icon: AppIcons.attributes,
    permission: Permissions.settings.manage,
    destination: SystemSettingsRoutes.settings,
    allowAuthenticatedRead: true,
  ),
];

List<DashboardCardDefinition> availableDashboardCards({
  required Iterable<DashboardCardDefinition> definitions,
  required Iterable<RouteItem> registeredRoutes,
  required bool Function(Permission permission) can,
  bool hasBranchRead = false,
  bool accessReady = false,
}) {
  final routes = {
    for (final route in registeredRoutes) '${route.name}|${route.path}',
  };

  return [
    for (final definition in definitions)
      if (routes.contains(
            '${definition.destination.name}|${definition.destination.path}',
          ) &&
          (can(definition.permission) ||
              (definition.allowBranchRead && hasBranchRead) ||
              (definition.allowAuthenticatedRead && accessReady)))
        definition,
  ];
}
