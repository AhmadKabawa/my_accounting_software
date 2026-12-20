import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/dialogs/finance_master_editor.dart';

FinanceMasterQuery financeMasterQueryForStat(
  FinanceMasterQuery current,
  String key,
) {
  final base = current.copyWith(
    page: 1,
    clearActive: true,
    clearAppliesTo: true,
    clearPaymentType: true,
  );
  if (key.startsWith('status:')) {
    return base.copyWith(
      active: switch (key) {
        'status:active' => true,
        'status:inactive' => false,
        _ => null,
      },
    );
  }
  if (key.startsWith('applies:')) {
    return base.copyWith(appliesTo: key.substring('applies:'.length));
  }
  if (key == 'payment:unset') {
    return base.copyWith(paymentTypeUnset: true);
  }
  if (key.startsWith('payment:')) {
    return base.copyWith(
      paymentType: key.substring('payment:'.length),
      paymentTypeUnset: false,
    );
  }
  return base;
}

Future<void> editFinanceMaster(
  BuildContext context,
  FinanceMasterCubit cubit, [
  FinanceMasterRow? row,
]) async {
  if (!cubit.canManage) return;
  await showAppFormDialog<FinanceMasterRow>(
    context,
    (_) => FinanceMasterEditor(cubit: cubit, original: row),
  );
}

Future<void> toggleFinanceMaster(
  BuildContext context,
  FinanceMasterCubit cubit,
  FinanceMasterRow row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active
        ? FinanceMasterKeys.deactivate
        : FinanceMasterKeys.activate,
    messageKey: FinanceMasterKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(row)).fold(
      (failure) => failure.messageKey,
      (_) => null,
    ),
  );
}

