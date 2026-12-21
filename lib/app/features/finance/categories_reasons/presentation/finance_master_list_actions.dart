import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/dialogs/finance_master_editor.dart';

FinanceMasterQuery financeMasterQueryForStat(
  FinanceMasterQuery current,
  String key,
) {
  final base = current.copyWith(page: 1);
  if (key == 'status:all') return base.copyWith(clearActive: true);
  if (key.startsWith('status:')) {
    final active = key == 'status:active';
    return base.copyWith(active: active, clearActive: current.active == active);
  }
  if (key.startsWith('applies:')) {
    final value = key.substring('applies:'.length);
    return base.copyWith(appliesTo: value, clearAppliesTo: current.appliesTo == value);
  }
  if (key == 'payment:unset') {
    return base.copyWith(clearPaymentType: true).copyWith(paymentTypeUnset: !current.paymentTypeUnset);
  }
  if (key.startsWith('payment:')) {
    final value = key.substring('payment:'.length);
    return base.copyWith(paymentType: value, paymentTypeUnset: false,
      clearPaymentType: current.paymentType == value && !current.paymentTypeUnset);
  }
  return current;
}

Future<FinanceMasterRow?> editFinanceMaster(
  BuildContext context,
  FinanceMasterCubit cubit, [
  FinanceMasterRow? row,
]) async {
  if (!cubit.canManage) return null;
  return showAppFormDialog<FinanceMasterRow>(
    context,
    (_) => FinanceMasterEditor(cubit: cubit, original: row),
  );
}
