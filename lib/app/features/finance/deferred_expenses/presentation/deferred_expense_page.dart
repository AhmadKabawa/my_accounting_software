import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

import '../data/deferred_expense_remote.dart';
import 'deferred_expense_keys.dart';
import 'deferred_expense_list_config.dart';
import 'deferred_expense_list_cubit.dart';

class DeferredExpensePage extends StatelessWidget {
  const DeferredExpensePage({
    super.key,
    required this.remote,
    required this.messages,
  });
  final DeferredExpenseRemote remote;
  final FlashMessages messages;

  static const read = Permission(
    'finance.expenses|accounting.view|accounting.post',
  );
  static const accrue = Permission('finance.expenses');
  static const pay = Permission('finance.payments');

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.can(read)) {
      return FinanceAccessPage(
        titleKey: DeferredExpenseKeys.title,
        access: access,
      );
    }
    final branch = access.state.selectedBranchId;
    if (branch == null) {
      return const FinanceStatusPage(
        titleKey: DeferredExpenseKeys.title,
        messageKey: DeferredExpenseKeys.selectBranch,
      );
    }
    return CrudListScreen(
      key: ValueKey((access.state.snapshot, branch)),
      config: deferredExpenseListConfig(
        () => DeferredExpenseListCubit(remote, branch, messages),
      ),
    );
  }
}
