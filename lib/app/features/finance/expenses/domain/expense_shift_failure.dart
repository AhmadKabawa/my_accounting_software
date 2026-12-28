import 'package:accounting_software/app/core/error/failures/failure.dart';

/// Business rejection codes from the shift-expense contract. Presentation
/// selects the user-facing message; Data does not import localization keys.
enum ExpenseShiftRejection { changed, noCashAccount, ambiguousCashAccount }

final class ExpenseShiftRejected extends ValidationFailure {
  const ExpenseShiftRejected(this.reason);

  final ExpenseShiftRejection reason;

  @override
  List<Object?> get props => [...super.props, reason];
}

final class ExpenseShiftUnavailable extends ServerFailure {
  const ExpenseShiftUnavailable();
}
