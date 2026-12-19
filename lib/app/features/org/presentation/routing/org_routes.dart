import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class OrgRoutes {
  static const management = RouteItem(
    '/organization/branches-warehouses',
    'organization.management',
  );

  static const List<RouteItem> all = [management];
}
