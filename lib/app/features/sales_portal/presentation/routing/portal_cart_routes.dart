import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

import 'sales_portal_routes.dart';

abstract final class PortalCartRoutes {
  static const cart = RouteItem('/sales-portal/cart', 'portalCart');
  static const saved = RouteItem('/sales-portal/cart/:uuid', 'portalSavedCart');
  static const orders = RouteItem('/sales-portal/orders', 'portalOrders');

  static String savedFor(String uuid) =>
      '${cart.path}/${Uri.encodeComponent(uuid)}';

  static bool allowed(AccessState state) =>
      PortalRoutes.canRead(state) &&
      state.snapshot!.permissions.any((p) => p.covers(PortalRoutes.order)) &&
      state.snapshot!.viewableBranches.any(
        (b) => b.id == state.selectedBranchId && b.canOperate,
      );
}
