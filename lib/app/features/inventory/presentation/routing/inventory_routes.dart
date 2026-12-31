import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class InventoryRoutes {
  static const overview = RouteItem('/inventory', 'inventory.overview');

  static String balancesPath(int warehouse, {int? product}) => Uri(
    path: balances.path,
    queryParameters: {
      'warehouse': '$warehouse',
      if (product != null) 'product': '$product',
    },
  ).toString();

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
  static String newAdjustmentPath(
    int? warehouse, {
    int? variant,
    String? reason,
  }) {
    final parameters = {
      if (warehouse != null) 'warehouse': '$warehouse',
      if (variant != null) 'variant': '$variant',
      if (reason != null) 'reason': reason,
    };
    return Uri(
      path: newAdjustment.path,
      queryParameters: parameters.isEmpty ? null : parameters,
    ).toString();
  }

  static const damaged = RouteItem('/inventory/damaged', 'inventory.damaged');
  static String adjustmentPath(int id) => '/inventory/adjustments/$id';
  static const transfers = RouteItem(
    '/inventory/transfers',
    'inventory.transfers',
  );
  static const newTransfer = RouteItem(
    '/inventory/transfers/new',
    'inventory.transfers.new',
  );
  static const transfer = RouteItem(
    '/inventory/transfers/:id',
    'inventory.transfers.detail',
  );

  static String newTransferPath({int? from, int? variant}) {
    final parameters = {
      if (from != null) 'from': '$from',
      if (variant != null) 'variant': '$variant',
    };
    return Uri(
      path: newTransfer.path,
      queryParameters: parameters.isEmpty ? null : parameters,
    ).toString();
  }

  static String transferPath(int id, {bool edit = false}) =>
      '/inventory/transfers/$id${edit ? "?edit=true" : ""}';
  static String historyPath(int id) => '/inventory/variants/$id';
}
