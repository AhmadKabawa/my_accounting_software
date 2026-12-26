import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_action_form.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_cubit.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class PayrollPage extends StatelessWidget {
  const PayrollPage({super.key, required this.remote});
  static const read = Permission('finance.manage|accounting.manage');
  static const post = Permission('accounting.post');
  static const pay = Permission('finance.payments');
  final PayrollRemote remote;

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
    final operating = access.canOperate(read);
    return BlocProvider(
      key: ValueKey(branch),
      create: (_) => PayrollEditorCubit(remote, branch)..read(null),
      child: _PayrollContent(
        canSave: operating,
        canAddEmployee:
            access.canOperateInSelectedBranch &&
            access.canAll(const [
              Permission('hr.view'),
              Permission('hr.manage'),
              Permission('parties.view'),
              Permission('parties.manage'),
            ]),
        canAccrue: operating && access.can(post),
        canPay: operating && access.can(pay),
      ),
    );
  }
}

class _PayrollContent extends StatefulWidget {
  const _PayrollContent({
    required this.canSave,
    required this.canAddEmployee,
    required this.canAccrue,
    required this.canPay,
  });
  final bool canSave, canAccrue, canPay, canAddEmployee;
  @override
  State<_PayrollContent> createState() => _PayrollContentState();
}

class _PayrollContentState extends State<_PayrollContent> {
  int? _employee;
  PayrollFormAction? _action;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PayrollEditorCubit>();
    return BlocBuilder<PayrollEditorCubit, PayrollState>(
      builder: (context, state) {
        final data = state.data;
        final error = state.error;
        if (error != null) {
          return FinanceStatusPage(
            titleKey: PayrollKeys.title,
            messageKey: error,
            onRetry: () => cubit.read(state.month),
          );
        }
        if (data == null) {
          return const FinanceStatusPage(
            titleKey: PayrollKeys.title,
            loading: true,
          );
        }
        return _buildData(context, cubit, data);
      },
    );
  }

  Widget _buildData(
    BuildContext context,
    PayrollEditorCubit cubit,
    PayrollData data,
  ) {
    final employee = data.employees
        .where((row) => row.id == _employee)
        .firstOrNull;
    final accrual = employee?.accrual;
    final canPay =
        widget.canPay && accrual != null && accrual.remaining.isPositive;
    final actions = [
      if (employee?.active == true && widget.canSave) PayrollFormAction.setup,
      if (canPay && data.accounts.isNotEmpty) PayrollFormAction.pay,
      if (employee?.active == true && widget.canPay && data.accounts.isNotEmpty)
        PayrollFormAction.advance,
      if (canPay && data.advances.any((row) => row.employee == employee!.id))
        PayrollFormAction.apply,
    ];
    final selected = actions.contains(_action) ? _action : null;
    return AppPageBody(
      child: FormSection(
        children: [
          AppPageHeader(
            titleKey: PayrollKeys.title,
            breadcrumb: AppButton(
              NavKeys.finance,
              onPressed: () => context.go(FinanceRoutes.overview.path),
            ),
          ),
          AppDatePickerField(
            label: PayrollKeys.month,
            value: data.month,
            lastDate: data.today,
            onChanged: (date) {
              setState(() => _action = null);
              cubit.read(date);
            },
          ),
          if (widget.canAddEmployee)
            AppButton(
              PayrollKeys.addEmployee,
              variant: AppButtonVariant.outlined,
              onPressed: () async {
                await context.push(OrgRoutes.employees.path);
                if (!cubit.isClosed) await cubit.read(data.month);
              },
            ),
          if (data.employees.isEmpty) ...[
            const AppText(PayrollKeys.noEmployees),
            if (!widget.canAddEmployee)
              const AppText(PayrollKeys.employeeManagePermission),
          ] else
            CoreEntityPickerField<int>(
              label: PayrollKeys.employee.tr(context: context),
              options: [
                for (final row in data.employees)
                  AppEntityOption(value: row.id, label: row.name),
              ],
              selected: employee == null ? const [] : [employee.id],
              onChanged: (values) => setState(() {
                _employee = values.firstOrNull;
                _action = null;
              }),
            ),
          if (employee != null) ...[
            _PayrollSummary(employee: employee, data: data),
            if (employee.active &&
                employee.terms != null &&
                accrual == null &&
                widget.canAccrue)
              AppButton(
                PayrollKeys.accrue,
                onPressed: () => _accrue(context, cubit, data, employee.id),
              ),
            if (actions.isNotEmpty)
              CoreEntityPickerField<PayrollFormAction>(
                label: PayrollKeys.action.tr(context: context),
                options: [
                  for (final action in actions)
                    AppEntityOption(
                      value: action,
                      label: action.label.tr(context: context),
                    ),
                ],
                selected: selected == null ? const [] : [selected],
                onChanged: (values) =>
                    setState(() => _action = values.firstOrNull),
              ),
            if (selected != null)
              PayrollActionForm(
                key: ValueKey((employee.id, data.month, selected)),
                action: selected,
                data: data,
                employee: employee,
                cubit: cubit,
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _accrue(
    BuildContext context,
    PayrollEditorCubit cubit,
    PayrollData data,
    int employee,
  ) async {
    final posted = await showConfirmDialog(
      context,
      titleKey: PayrollKeys.accrue,
      messageKey: PayrollKeys.confirm,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () => cubit.submit(
        () => cubit.remote.accrue(cubit.branch, employee, data.month),
      ),
    );
    if (posted && !cubit.isClosed) await cubit.read(data.month);
  }
}

class _PayrollSummary extends StatelessWidget {
  const _PayrollSummary({required this.employee, required this.data});
  final PayrollEmployee employee;
  final PayrollData data;

  @override
  Widget build(BuildContext context) {
    final terms = employee.terms;
    final accrual = employee.accrual;
    return AppCard(
      child: FormSection(
        children: [
          const AppText(PayrollKeys.terms, type: AppTextType.titleSmall),
          if (terms == null)
            const AppText(PayrollKeys.noTerms)
          else ...[
            AppMoneyText(
              money: terms.amount,
              currency: data.currencies[terms.amount.currencyId]!,
            ),
            const AppText(PayrollKeys.dueDay),
            AppText.raw(
              MaterialLocalizations.of(context).formatDecimal(terms.dueDay),
            ),
          ],
          const AppText(PayrollKeys.accrual, type: AppTextType.titleSmall),
          if (accrual == null)
            const AppText(PayrollKeys.noAccrual)
          else ...[
            const AppText(PayrollKeys.dueDate),
            AppDateText(value: accrual.due, dateOnly: true),
            AppMoneyText(
              money: accrual.amount,
              currency: data.currencies[accrual.amount.currencyId]!,
            ),
            const AppText(PayrollKeys.remaining),
            AppMoneyText(
              money: accrual.remaining,
              currency: data.currencies[accrual.remaining.currencyId]!,
            ),
          ],
          for (final row in data.advances.where(
            (row) => row.employee == employee.id,
          )) ...[
            const AppText(PayrollKeys.advanceBalance),
            AppDateText(value: row.date, dateOnly: true),
            AppMoneyText(
              money: row.remaining,
              currency: data.currencies[row.remaining.currencyId]!,
            ),
          ],
        ],
      ),
    );
  }
}
