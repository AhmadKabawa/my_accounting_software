import 'package:accounting_software/app/core/error/failures/failure.dart';

import '../domain/expense_shift_failure.dart';
import 'expense_keys.dart';

/// Preserve the existing Failure/AppKey UI contract at the presentation edge.
Failure localizeExpenseShiftFailure(Failure failure) => switch (failure) {
  ExpenseShiftRejected(:final reason) => ValidationFailure(
    messageKey: switch (reason) {
      ExpenseShiftRejection.changed => ExpenseKeys.shiftChanged,
      ExpenseShiftRejection.noCashAccount => ExpenseKeys.shiftNoCashAccount,
      ExpenseShiftRejection.ambiguousCashAccount =>
        ExpenseKeys.shiftAmbiguousCash,
    },
    statusCode: failure.statusCode,
  ),
  ExpenseShiftUnavailable() => ServerFailure(
    messageKey: ExpenseKeys.shiftServiceUnavailable,
    statusCode: failure.statusCode,
  ),
  _ => failure,
};
