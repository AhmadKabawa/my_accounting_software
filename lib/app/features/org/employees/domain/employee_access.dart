import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';

abstract final class EmployeeAccess {
  static const read = Permission('hr.view');
  static const hrManage = Permission('hr.manage');
  static const partyManage = Permission('parties.manage');
  static const partyRead = Permission('parties.view');
  static bool canManage(AccessCubit access) =>
      access.canAll([read, hrManage, partyManage, partyRead]);
  static bool canOperate(AccessCubit access, int branch) =>
      canManage(access) &&
      (access.state.snapshot?.branches.any(
            (b) => b.id == branch && b.canView && b.canOperate,
          ) ??
          false);
}
