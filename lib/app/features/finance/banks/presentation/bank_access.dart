import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';

class BankAccess {
  const BankAccess(this.access);
  final AccessCubit access;

  bool get ready => access.state.isReady;

  static final _manageBanks = Permission.anyOf([
    Permissions.finance.manage,
    Permissions.masterData.manage,
  ]);

  static final _readAccounts = Permission.anyOf([
    Permissions.finance.view,
    Permissions.finance.manage,
    Permissions.finance.payments,
    Permissions.accounting.view,
    Permissions.pos.session,
    Permissions.pos.manage,
    Permissions.reconcile.cash,
    Permissions.sales.post,
  ]);

  static final readDirectory = Permission.anyOf([_readAccounts, _manageBanks]);

  bool get manageBanks => can(_manageBanks);
  bool get readAccounts => can(_readAccounts);
  bool get canListBanks => can(readDirectory);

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

