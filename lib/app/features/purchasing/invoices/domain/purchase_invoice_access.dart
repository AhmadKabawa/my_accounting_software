import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';

/// UI-only policy derived from the successful get_my_access snapshot.
/// The database remains the final authority for every operation.
abstract final class PurchaseInvoiceAccess {
  static final viewPermission = Permission.anyOf(const [
    Permission('purchasing.view'),
    Permission('purchasing.create'),
    Permission('purchasing.post'),
    Permission('accounting.view'),
    Permission('reports.view'),
    Permission('finance.view'),
  ]);
  static const createPermission = Permission('purchasing.create');
  static const postPermission = Permission('purchasing.post');
  static const centralPermission = Permission('warehouse.central.access');
  static const costsPermission = Permission('costs.view');
  static const manualFxPermission = Permission('fx.rate.manual');
  static const paymentsPermission = Permission('finance.payments');

  static Object sessionScope(AccessSnapshot access, int? selectedBranch) {
    final branches = [
      for (final branch in access.branches)
        if (branch.canView) '${branch.id}:${branch.canOperate}',
    ]..sort();
    final allowed = receivingWarehouseIds(access);
    final receiving = [
      for (final warehouse in access.warehouses)
        if (allowed.contains(warehouse.id))
          '${warehouse.id}:${warehouse.branchId}',
    ]..sort();
    return (
      access.userId,
      selectedBranch,
      branches.join(','),
      receiving.join(','),
      can(access, viewPermission),
      can(access, createPermission),
      can(access, costsPermission),
      can(access, postPermission),
      can(access, manualFxPermission),
      can(access, paymentsPermission),
    );
  }

  static bool can(AccessSnapshot? access, Permission permission) =>
      access != null &&
      access.permissions.any((granted) => granted.covers(permission));

  static bool canView(AccessSnapshot? access, int branchId) =>
      can(access, viewPermission) &&
      access!.branches.any((branch) => branch.id == branchId && branch.canView);

  static bool canOperate(
    AccessSnapshot? access,
    int branchId,
    Permission permission,
  ) =>
      canView(access, branchId) &&
      can(access, permission) &&
      access!.branches.any(
        (branch) => branch.id == branchId && branch.canOperate,
      );

  static Set<int> receivingWarehouseIds(AccessSnapshot? access) {
    if (!can(access, viewPermission)) return const {};
    return {
      for (final warehouse in access!.warehouses)
        if (warehouse.type != 'DAMAGED' &&
            warehouse.type != 'RETURNS' &&
            (warehouse.type != 'CENTRAL' && warehouse.branchId != null ||
                can(access, centralPermission)))
          warehouse.id,
    };
  }
}
