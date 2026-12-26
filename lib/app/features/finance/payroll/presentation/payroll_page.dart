import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

import '../data/payroll_remote.dart';
import 'payroll_access.dart';
import 'payroll_cubit.dart';
import 'payroll_employee_detail.dart';
import 'payroll_keys.dart';
import 'payroll_list_config.dart';
import 'payroll_list_cubit.dart';

class PayrollPage extends StatelessWidget {
  const PayrollPage({
    super.key,
    required this.remote,
    required this.messages,
    this.employee,
    this.month,
  });
  static const read = PayrollAccess.read;
  static const post = PayrollAccess.post;
  static const pay = PayrollAccess.pay;
  final PayrollRemote remote;
  final FlashMessages messages;
  final int? employee;
  final DateTime? month;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.can(read)) {
      return FinanceAccessPage(titleKey: PayrollKeys.title, access: access);
    }
    final branch = access.state.selectedBranchId;
    if (branch == null) {
      return const FinanceStatusPage(
        titleKey: PayrollKeys.title,
        messageKey: PayrollKeys.branch,
      );
    }
    if (employee case final employeeId?) {
      return BlocProvider(
        key: ValueKey((access.state.snapshot, branch, month, employeeId)),
        create: (_) =>
            PayrollEditorCubit(remote, branch)
              ..read(month, employee: employeeId),
        child: PayrollEmployeeDetail(employeeId: employeeId, access: access),
      );
    }
    return CrudListScreen(
      key: ValueKey((access.state.snapshot, branch, month)),
      config: payrollListConfig(
        () => PayrollListCubit(remote, branch, month, messages),
        addEmployee: (context) => context.push<void>(OrgRoutes.employees.path),
      ),
    );
  }
}
