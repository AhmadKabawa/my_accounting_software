import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';

class ReturnAccess {
  const ReturnAccess(this.snapshot);
  final AccessSnapshot? snapshot;
  static const read = Permission(
    'purchasing.view|purchasing.return|accounting.view|reports.view|finance.view',
  );
  static const write = Permission('purchasing.return');
  static const costs = Permission('costs.view');
  static const payments = Permission('finance.payments');
  static const stockRead = Permission(
    'inventory.view|accounting.view|reports.view',
  );
  static const invoiceRead = Permission(
    'purchasing.view|purchasing.create|purchasing.post|accounting.view|reports.view|finance.view',
  );

  bool can(Permission permission) =>
      snapshot?.permissions.any((p) => p.covers(permission)) ?? false;
  bool get canWrite => can(write) && can(costs);
  List<AccessBranch> get branches => snapshot?.viewableBranches ?? const [];
  bool operates(int branch) =>
      canWrite && branches.any((b) => b.id == branch && b.canOperate);
  List<AccessWarehouse> warehouses(int branch) => !operates(branch)
      ? const []
      : [
          for (final w in snapshot!.warehouses)
            if ((w.branchId == branch || w.branchId == null) &&
                (w.branchId != null && w.type != 'CENTRAL' ||
                    can(const Permission('warehouse.central.access'))))
              w,
        ];
  bool canRefund(int branch) => operates(branch) && can(payments);
}
