import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';

class CashboxAccess {
  const CashboxAccess(this.access);
  final AccessCubit access;
  bool get ready => access.state.isReady;
  bool get canRead => ready && access.canAny([
    Permissions.finance.view, Permissions.finance.manage,
    Permissions.finance.payments, Permissions.accounting.view,
    Permissions.pos.session, Permissions.pos.manage,
    Permissions.reconcile.cash, Permissions.sales.post,
  ]);
  bool get canManage => ready && access.canAny([
    Permissions.finance.manage, Permissions.pos.manage,
  ]);
  bool canReadBranch(int id) => canRead &&
      access.state.snapshot!.branches.any((b) => b.id == id && b.canView);
  bool canWriteBranch(int id) =>
      canManage && operatingBranchIds.contains(id);
  List<int> get operatingBranchIds => !ready ? const [] : [
    for (final branch in access.state.snapshot!.branches)
      if (branch.canView && branch.canOperate) branch.id,
  ];
}

