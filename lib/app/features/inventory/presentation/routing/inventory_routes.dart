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
  static const adjustments = RouteItem(
    '/inventory/adjustments',
    'inventory.adjustments',
  );
  static const newAdjustment = RouteItem(
    '/inventory/adjustments/new',
    'inventory.adjustments.new',
  );
  static const adjustment = RouteItem(
    '/inventory/adjustments/:id',
    'inventory.adjustments.detail',
  );
  static String newAdjustmentPath(int? warehouse) => warehouse == null
      ? newAdjustment.path
      : '${newAdjustment.path}?warehouse=$warehouse';
  static String adjustmentPath(int id) => '/inventory/adjustments/$id';
  static String historyPath(int id) => '/inventory/variants/$id';
}
