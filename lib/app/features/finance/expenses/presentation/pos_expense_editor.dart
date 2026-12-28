import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../data/expense_receipts.dart';
import '../data/expenses_repository.dart';
import '../data/pos_expense_remote.dart';
import '../domain/expense_access.dart';
import 'expense_editor.dart';
import 'expense_keys.dart';
import 'expense_shift_messages.dart';

Future<void> launchPosExpenseEditor(
  BuildContext context, {
  required AccessCubit access,
  required ExpensesRepository repository,
  required ExpenseReceipts receipts,
  required int session,
}) async {
  final user = access.state.snapshot?.userId;
  final result = await PosExpenseRemote(repository.api).context(session);
  final shift = result.fold(
    (failure) => throw localizeExpenseShiftFailure(failure),
    (shift) => shift,
  );
  if (!context.mounted) return;
  if (access.state.snapshot?.userId != user ||
      !ExpenseAccess.canWrite(access, shift.branch)) {
    throw const PermissionFailure();
  }

  final lookups = await repository.lookups(
    shift.branch,
    readParties: access.can(ExpenseAccess.parties),
  );
  if (!context.mounted) return;
  if (access.state.snapshot?.userId != user ||
      !ExpenseAccess.canWrite(access, shift.branch)) {
    throw const PermissionFailure();
  }
  final data = lookups.fold((failure) => throw failure, (data) => data);
  if (!data.categories.any((category) => category.active)) {
    throw const ValidationFailure(messageKey: ExpenseKeys.noCategories);
  }
  await showExpenseEditor(
    context,
    access: access,
    branch: shift.branch,
    lookups: data,
    repository: repository,
    receipts: receipts,
    shift: shift,
  );
}
