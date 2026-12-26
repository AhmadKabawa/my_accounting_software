import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';

abstract final class PayrollAccess {
  static const read = Permission('finance.manage|accounting.manage');
  static const post = Permission('accounting.post');
  static const pay = Permission('finance.payments');

  static bool operates(AccessCubit access, int branch) =>
      access.state.selectedBranchId == branch && access.canOperate(read);

  static bool canAddEmployee(AccessCubit access) =>
      access.canOperateInSelectedBranch &&
      access.canAll(const [
        Permission('hr.view'),
        Permission('hr.manage'),
        Permission('parties.view'),
        Permission('parties.manage'),
      ]);
}
