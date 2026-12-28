import 'expense.dart';

/// Display and validation context issued by the open shift service.
final class ExpenseShiftContext {
  const ExpenseShiftContext({
    required this.session,
    required this.branch,
    required this.branchName,
    required this.account,
    required this.currency,
  });

  final int session, branch;
  final String branchName;
  final ExpenseOption account;
  final ExpenseCurrency currency;

  bool matches(ExpenseDraft draft) =>
      draft.branchId == branch &&
      draft.accountId == account.id &&
      draft.amount.currencyId == currency.id;
}
