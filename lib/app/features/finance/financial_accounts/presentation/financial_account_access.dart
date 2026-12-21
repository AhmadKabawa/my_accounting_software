import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';

class FinancialAccountAccess {
  const FinancialAccountAccess(this.access);
  final AccessCubit access;

  bool get read => access.state.isReady && access.canAny([
    Permissions.finance.view, Permissions.finance.manage,
    Permissions.finance.payments, Permissions.accounting.view,
    Permissions.pos.session, Permissions.pos.manage,
    Permissions.reconcile.cash, Permissions.sales.post,
  ]);
  bool get manage => read && access.can(Permissions.finance.manage);
  bool get seeBalances => read && access.canAny([
    Permissions.finance.view, Permissions.accounting.view,
    Permissions.reconcile.cash, Permissions.reports.view,
  ]);
  List<int> get operatingBranches => !manage ? const [] : [
    for (final branch in access.state.snapshot!.branches)
      if (branch.canView && branch.canOperate) branch.id,
  ];
  bool canWrite(int? branchId) =>
      manage && (branchId == null || operatingBranches.contains(branchId));
}

