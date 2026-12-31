import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PortalRoutes {
  static const catalog = RouteItem('/sales-portal', 'portalCatalog');
  static const product = RouteItem('/sales-portal/products/:productId', 'portalProduct');
  static const policy = RouteItem('/sales-portal/settings', 'portalSettings');
  static const access = Permission('sales_portal.access');
  static const order = Permission('sales_portal.order');
  static const otherBranches = Permission('sales_portal.other_branches');
  static const settings = Permission('sales_portal.settings');

  static String productFor(int id) => '${catalog.path}/products/$id';

  static bool canRead(AccessState state) {
    final snapshot = state.snapshot;
    return state.isReady &&
        snapshot != null &&
        snapshot.permissions.any((p) => p.covers(access)) &&
        snapshot.viewableBranches.any((b) => b.id == state.selectedBranchId);
  }

  static bool onlyPortal(AccessState state) =>
      canRead(state) &&
      !state.snapshot!.isSuperAdmin &&
      state.snapshot!.permissions.every((p) =>
          p.value.startsWith('sales_portal.') || p.value == 'parties.quick_add');
}
