import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class InventoryRoutes {
  static const balances = RouteItem(
    '/inventory/balances',
    'inventory.balances',
  );
  static const history = RouteItem(
    '/inventory/variants/:variantId',
    'inventory.history',
  );
  static String historyPath(int id) => '/inventory/variants/$id';
}
