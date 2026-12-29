import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class ReorderRoutes {
  static const list = RouteItem(
    '/inventory/reorder-levels',
    'inventory.reorderLevels',
  );

  static String path(int? warehouse, {int? product}) {
    if (warehouse == null && product == null) return list.path;
    return Uri(
      path: list.path,
      queryParameters: {
        if (warehouse != null) 'warehouse': '$warehouse',
        if (product != null) 'product': '$product',
      },
    ).toString();
  }
}
