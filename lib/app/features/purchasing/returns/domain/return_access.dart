import 'package:equatable/equatable.dart';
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

  /// Only fields used by return authorization, not profile names or unrelated
  /// grants. Distinguishes a genuinely new working scope from a refresh.
  ReturnScopeKey? scopeKey(int? selectedBranchId) {
    final current = snapshot;
    if (current == null) return null;
    return ReturnScopeKey(
      userId: current.userId,
      selectedBranchId: selectedBranchId,
      superAdmin: current.isSuperAdmin,
      permissions: {
        for (final requirement in [read, write, costs, payments, stockRead,
          invoiceRead, const Permission('warehouse.central.access')])
          for (final permission in requirement.value.split('|'))
            if (can(Permission(permission))) permission,
      },
      branches: {for (final b in branches) (b.id, b.canOperate)},
      warehouses: {
        for (final b in branches)
          for (final w in warehouses(b.id)) (b.id, w.id, w.branchId, w.type, w.isSellable),
      },
    );
  }
}

final class ReturnScopeKey extends Equatable {
  const ReturnScopeKey({required this.userId, required this.selectedBranchId,
    required this.superAdmin, required this.permissions, required this.branches,
    required this.warehouses});
  final String userId;
  final int? selectedBranchId;
  final bool superAdmin;
  final Set<String> permissions;
  final Set<(int, bool)> branches;
  final Set<(int, int, int?, String, bool)> warehouses;

  @override
  List<Object?> get props => [userId, selectedBranchId, superAdmin, permissions, branches, warehouses];
}
