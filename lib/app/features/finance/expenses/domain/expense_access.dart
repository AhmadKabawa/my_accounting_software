import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';

abstract final class ExpenseAccess {
  static const read = Permission(
    'finance.view|finance.expenses|accounting.view|reports.view',
  );
  static const manage = Permission('finance.expenses');
  static const reverse = Permission('accounting.post');
  static const parties = Permission('parties.view');

  static bool canRead(AccessCubit access, int branch) =>
      access.state.selectedBranchId == branch && canViewBranch(access, branch);
  static bool canViewBranch(AccessCubit access, int branch) =>
      access.can(read) &&
      (access.state.snapshot?.viewableBranches.any((b) => b.id == branch) ??
          false);
  static bool canWrite(AccessCubit access, int branch) =>
      canRead(access, branch) && access.canOperate(manage);
  static bool canReverse(AccessCubit access, int branch) =>
      canRead(access, branch) && access.canOperate(reverse);
}
