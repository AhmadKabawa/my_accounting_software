import 'package:accounting_software/app/core/access/permission.dart';

/// Shared read requirement for financial accounts and cashboxes. Keep the
/// sidebar visibility rule and Finance overview cards on the same contract.
abstract final class FinancePermissions {
  static const financialRead = Permission(
    'finance.view|finance.manage|finance.payments|accounting.view|'
    'pos.session|pos.manage|reconcile.cash|sales.post',
  );
}
