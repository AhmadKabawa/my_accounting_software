import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_cubit.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_form.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class DeferredExpensePage extends StatelessWidget {
  const DeferredExpensePage({super.key, required this.remote});
  final DeferredExpenseRemote remote;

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
    final canAccrue = access.canOperate(accrue);
    return BlocProvider(
      key: ValueKey(branch),
      create: (_) => DeferredExpenseEditorCubit(remote, branch)..read(),
      child: _DeferredExpenseContent(
        canAccrue: canAccrue,
        canSettle: canAccrue && access.can(pay),
      ),
    );
  }
}

class _DeferredExpenseContent extends StatefulWidget {
  const _DeferredExpenseContent({
    required this.canAccrue,
    required this.canSettle,
  });
  final bool canAccrue;
  final bool canSettle;

  @override
  State<_DeferredExpenseContent> createState() =>
      _DeferredExpenseContentState();
}

class _DeferredExpenseContentState extends State<_DeferredExpenseContent> {
  int? _expenseId;
  bool _posted = false;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DeferredExpenseEditorCubit>();
    return BlocBuilder<DeferredExpenseEditorCubit, DeferredExpenseState>(
      builder: (context, state) => switch (state) {
        DeferredExpenseLoading() => const FinanceStatusPage(
          titleKey: DeferredExpenseKeys.title,
          loading: true,
        ),
        DeferredExpenseFailure(:final failure) => FinanceStatusPage(
          titleKey: DeferredExpenseKeys.title,
          messageKey: failure.messageKey,
          onRetry: cubit.read,
        ),
        DeferredExpenseReady(:final batch, :final hasPrevious) => _content(
          context,
          cubit,
          batch,
          hasPrevious,
        ),
      },
    );
  }

  Widget _content(
    BuildContext context,
    DeferredExpenseEditorCubit cubit,
    DeferredExpenseBatch batch,
    bool hasPrevious,
  ) {
    final target = batch.documents
        .where((row) => row.id == _expenseId)
        .firstOrNull;
    final canPay = widget.canSettle && (target?.remaining.isPositive ?? false);
    return AppPageBody(
      child: FormSection(
        children: [
          AppPageHeader(
            titleKey: DeferredExpenseKeys.title,
            breadcrumb: AppButton(
              NavKeys.finance,
              onPressed: () => context.go(FinanceRoutes.overview.path),
            ),
          ),
          if (_posted) const AppText(DeferredExpenseKeys.posted),
          if (widget.canAccrue)
            DeferredExpenseForm(
              batch: batch,
              cubit: cubit,
              onPosted: _onPosted,
            ),
          AppCard(
            child: FormSection(
              children: [
                if (batch.documents.isEmpty)
                  const AppText(DeferredExpenseKeys.noRecords)
                else
                  CoreEntityPickerField<int>(
                    label: DeferredExpenseKeys.expense.tr(context: context),
                    options: [
                      for (final row in batch.documents)
                        AppEntityOption(
                          value: row.id,
                          label: row.name,
                          subtitle: '#${row.id}',
                        ),
                    ],
                    selected: target == null ? const [] : [target.id],
                    onChanged: (values) =>
                        setState(() => _expenseId = values.firstOrNull),
                  ),
                if (target != null && !canPay) ...[
                  const AppText(DeferredExpenseKeys.remaining),
                  AppMoneyText(
                    money: target.remaining,
                    currency: batch.currencies[target.remaining.currencyId]!,
                  ),
                ],
                if (hasPrevious)
                  AppButton(
                    DeferredExpenseKeys.previous,
                    onPressed: cubit.previous,
                  ),
                if (batch.hasNext)
                  AppButton(
                    DeferredExpenseKeys.next,
                    onPressed: () => cubit.next(batch.documents.last.id),
                  ),
              ],
            ),
          ),
          if (target != null && canPay)
            DeferredExpenseForm(
              key: ValueKey(target.id),
              expense: target,
              batch: batch,
              cubit: cubit,
              onPosted: _onPosted,
            ),
        ],
      ),
    );
  }

  void _onPosted() {
    setState(() => _posted = true);
    context.read<DeferredExpenseEditorCubit>().refreshAfterPosting();
  }
}
