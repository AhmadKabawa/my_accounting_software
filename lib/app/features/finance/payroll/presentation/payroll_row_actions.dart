import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';

import '../data/payroll_remote.dart';
import '../domain/payroll.dart';
import 'payroll_access.dart';
import 'payroll_action_form.dart';
import 'payroll_cubit.dart';
import 'payroll_keys.dart';

List<AppRowAction> payrollRowActions(
  BuildContext context, {
  required AccessCubit access,
  required PayrollRemote remote,
  required int branch,
  required PayrollEmployee employee,
  required PayrollData? data,
  required Future<void> Function() reload,
}) {
  if (data == null || !PayrollAccess.operates(access, branch)) return [];
  final accrual = employee.accrual;
  final canMove = access.can(PayrollAccess.pay);
  final outstanding = accrual?.remaining.isPositive ?? false;

  Future<void> edit(PayrollFormAction action) async {
    final cubit = PayrollEditorCubit(remote, branch);
    try {
      final saved = await showPayrollAction(
        context,
        action: action,
        data: data,
        employee: employee,
        cubit: cubit,
        access: access,
      );
      if (saved && context.mounted) await reload();
    } finally {
      await cubit.close();
    }
  }

  return [
    if (employee.active)
      AppRowAction(
        icon: AppIcons.edit,
        labelKey: PayrollKeys.saveTerms,
        onPressed: () => edit(PayrollFormAction.setup),
      ),
    if (employee.active &&
        employee.terms != null &&
        accrual == null &&
        access.can(PayrollAccess.post))
      AppRowAction(
        icon: AppIcons.check,
        labelKey: PayrollKeys.accrue,
        onPressed: () async {
          final cubit = PayrollEditorCubit(remote, branch);
          try {
            final posted = await showConfirmDialog(
              context,
              titleKey: PayrollKeys.accrue,
              messageKey: PayrollKeys.confirm,
              severity: ConfirmDialogSeverity.warning,
              onConfirm: () async {
                if (!PayrollAccess.operates(access, branch) ||
                    !access.can(PayrollAccess.post)) {
                  return ErrorKeys.permission;
                }
                return cubit.submit(
                  () => remote.accrue(branch, employee.id, data.month),
                );
              },
            );
            if (posted && context.mounted) await reload();
          } finally {
            await cubit.close();
          }
        },
      ),
    if (canMove && outstanding && data.accounts.isNotEmpty)
      AppRowAction(
        icon: AppIcons.payment,
        labelKey: PayrollKeys.pay,
        onPressed: () => edit(PayrollFormAction.pay),
      ),
    if (canMove && employee.active && data.accounts.isNotEmpty)
      AppRowAction(
        icon: AppIcons.cash,
        labelKey: PayrollKeys.advance,
        onPressed: () => edit(PayrollFormAction.advance),
      ),
    if (canMove &&
        outstanding &&
        data.advances.any((row) => row.employee == employee.id))
      AppRowAction(
        icon: AppIcons.checklist,
        labelKey: PayrollKeys.apply,
        onPressed: () => edit(PayrollFormAction.apply),
      ),
  ];
}
