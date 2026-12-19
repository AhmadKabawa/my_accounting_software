import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class OrgRoutes {
  static const management = RouteItem('/org/branches', 'organization.management');
  static const details = RouteItem('/org/branches/:id', 'organization.details');
  static const legacy = RouteItem(
    '/organization/branches-warehouses',
    'organization.legacy',
  );

  static const List<RouteItem> all = [management, legacy];
}
