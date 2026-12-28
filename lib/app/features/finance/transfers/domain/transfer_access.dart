import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';

abstract final class TransferAccess {
  static final read = Permission.anyOf([
    Permissions.finance.view, Permissions.finance.manage, Permissions.accounting.view,
  ]);
  static final write = Permissions.finance.manage;

  static bool canAccount(AccessSnapshot? snapshot, TransferAccount? account) =>
      snapshot != null && account != null &&
      (account.branchId == null || snapshot.branches.any(
        (branch) => branch.id == account.branchId && branch.canView && branch.canOperate,
      ));
}
