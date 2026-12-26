import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class ReorderRoutes {
  static const list = RouteItem('/inventory/reorder-levels', 'inventory.reorderLevels');

  static String path(int? warehouse) =>
      warehouse == null ? list.path : '${list.path}?warehouse=$warehouse';
}
