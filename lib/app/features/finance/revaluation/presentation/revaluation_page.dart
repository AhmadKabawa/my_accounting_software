import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

import '../domain/revaluation_repository.dart';
import 'revaluation_cubit.dart';
import 'revaluation_keys.dart';
import 'revaluation_list_config.dart';
import 'revaluation_list_cubit.dart';
import 'revaluation_period_detail.dart';

class RevaluationPage extends StatelessWidget {
  const RevaluationPage({
    super.key,
    required this.remote,
    required this.messages,
    this.period,
  });
  static const read = Permission('accounting.view|accounting.post');
  static const manage = Permission('accounting.post');
  final RevaluationRepository remote;
  final FlashMessages messages;
  final int? period;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.can(read)) {
      return FinanceAccessPage(titleKey: RevaluationKeys.title, access: access);
    }
    final branch = access.state.selectedBranchId;
    if (branch == null) {
      return const FinanceStatusPage(
        titleKey: RevaluationKeys.title,
        messageKey: RevaluationKeys.selectBranch,
      );
    }
    if (period case final selected?) {
      return BlocProvider(
        key: ValueKey((access.state.snapshot, branch, selected)),
        create: (_) => RevaluationEditorCubit(remote, branch)..read(selected),
        child: RevaluationPeriodDetail(access: access),
      );
    }
    return CrudListScreen(
      key: ValueKey((access.state.snapshot, branch)),
      config: revaluationListConfig(
        () => RevaluationListCubit(remote, branch, messages),
      ),
    );
  }
}
