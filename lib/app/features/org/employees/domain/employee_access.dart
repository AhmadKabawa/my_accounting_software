import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';

abstract final class EmployeeAccess {
  static const read = Permission('hr.view');
  static const hrManage = Permission('hr.manage');
  static const partyManage = Permission('parties.manage');
  static const partyRead = Permission('parties.view');
  static bool canManage(AccessCubit access) =>
      access.canAll([read, hrManage, partyRead]);
  static bool canCreateParty(AccessCubit access) =>
      canManage(access) && access.can(partyManage);
  static bool canEdit(AccessCubit access) => canCreateParty(access);
  static int? defaultBranch(AccessCubit access) {
    final selected = access.state.selectedBranchId;
    if (selected != null && canOperate(access, selected)) return selected;
    final eligible =
        access.state.snapshot?.viewableBranches
            .where((branch) => branch.canOperate)
            .map((branch) => branch.id)
            .toList() ??
        [];
    eligible.sort();
    return canManage(access) ? eligible.firstOrNull : null;
  }

  static bool canOperate(AccessCubit access, int branch) =>
      canManage(access) &&
      (access.state.snapshot?.branches.any(
            (b) => b.id == branch && b.canView && b.canOperate,
          ) ??
          false);
}
