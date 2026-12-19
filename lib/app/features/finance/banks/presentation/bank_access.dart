import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';

class BankAccess {
  const BankAccess(this.access);
  final AccessCubit access;

  bool get ready => access.state.isReady;

  bool get manageBanks => ready && access.canAny([
    Permissions.finance.manage,
    Permissions.masterData.manage,
  ]);

  bool get readAccounts => ready && access.canAny([
    Permissions.finance.view,
    Permissions.finance.manage,
    Permissions.finance.payments,
    Permissions.accounting.view,
    Permissions.pos.session,
    Permissions.pos.manage,
    Permissions.reconcile.cash,
    Permissions.sales.post,
  ]);

  bool get manageAccounts => ready && access.can(Permissions.finance.manage);

  bool canWriteAccount(int? branchId) =>
      manageAccounts && (branchId == null ||
          operatingBranchIds.contains(branchId));

  List<int> get operatingBranchIds => !ready ? const [] : [
    for (final branch in access.state.snapshot!.branches)
      if (branch.canView && branch.canOperate) branch.id,
  ];

  bool can(Permission permission) => ready && access.can(permission);
}

