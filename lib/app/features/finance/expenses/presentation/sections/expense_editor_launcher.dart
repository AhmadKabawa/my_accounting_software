part of '../expense_editor.dart';

Future<bool> showExpenseEditor(
  BuildContext context, {
  required AccessCubit access,
  required int branch,
  required ExpenseLookups lookups,
  required ExpensesRepository repository,
  required ExpenseReceipts receipts,
  Expense? original,
  int? categoryId,
  ExpenseShiftContext? shift,
}) async {
  if (!ExpenseAccess.canWrite(access, branch) ||
      (shift != null && (shift.branch != branch || original != null)))
    return false;
  final user = access.state.snapshot?.userId;
  final lastAccount = user == null || original != null || shift != null
      ? null
      : await repository.lastCashAccount(user, branch);
  if (!context.mounted ||
      access.state.snapshot?.userId != user ||
      !ExpenseAccess.canWrite(access, branch))
    return false;
  final submission = ExpenseSubmission(
    repository,
    access,
    branch,
    originalId: original?.id,
    shift: shift,
  );
  try {
    final result = await showTransactionDialog<bool>(
      context,
      (_) => ExpenseEditor(
        submission: submission,
        lookups: lookups,
        receipts: receipts,
        categoryId: categoryId,
        lastCashAccount: lastAccount,
        original: original,
      ),
    );
    // A confirmed draft can exist even if the user closed after failed posting.
    return result == true || submission.state.id != null;
  } finally {
    await submission.close();
  }
}
