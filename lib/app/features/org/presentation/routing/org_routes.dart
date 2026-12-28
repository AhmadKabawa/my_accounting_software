import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class OrgRoutes {
  static const employees = RouteItem(
    '/org/employees',
    'organization.employees',
  );
  static const overview = RouteItem('/organization', 'organization.overview');
  static const managementPath = '/org/branches';
  static const management = RouteItem(
    managementPath,
    'organization.management',
  );
  static const details = RouteItem('/org/branches/:id', 'organization.details');
  static const warehouses = RouteItem(
    '/org/branches/:id/warehouses',
    'organization.warehouses',
  );
  static const central = RouteItem(
    '/org/warehouses/central',
    'organization.central',
  );
  static const legacy = RouteItem(
    '/organization/branches-warehouses',
    'organization.legacy',
  );

  static const posTerminals = RouteItem(
    '/org/pos-terminals',
    'organization.posTerminals',
  );
  static const newPosTerminal = RouteItem(
    '/org/pos-terminals/new',
    'organization.newPosTerminal',
  );

  static const List<RouteItem> all = [
    overview,
    management,
    legacy,
    posTerminals,
    newPosTerminal,
  ];
}
