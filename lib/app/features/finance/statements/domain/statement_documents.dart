import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:equatable/equatable.dart';

class StatementOpenDocument extends Equatable {
  const StatementOpenDocument({
    required this.id,
    required this.kind,
    required this.partyId,
    required this.branchId,
    required this.number,
    required this.remaining,
    required this.overdueDays,
    this.due,
  });

  final int id, partyId, branchId, overdueDays;
  final String kind, number;
  final Money remaining;
  final DateTime? due;

  @override
  List<Object?> get props => [
    id,
    kind,
    partyId,
    branchId,
    number,
    remaining,
    overdueDays,
    due,
  ];
}

class StatementAdvance extends Equatable {
  const StatementAdvance({
    required this.id,
    required this.paymentId,
    required this.date,
    required this.number,
    required this.original,
    required this.applied,
    required this.remaining,
  });

  static Money balance(int currencyId, Iterable<StatementAdvance> rows) =>
      Money.sum(currencyId, rows.map((a) => a.remaining));

  final int id, paymentId;
  final DateTime date;
  final String? number;
  final Money original, applied, remaining;

  @override
  List<Object?> get props => [
    id,
    paymentId,
    date,
    number,
    original,
    applied,
    remaining,
  ];
}

class StatementAllocation extends Equatable {
  const StatementAllocation(this.document, this.amount);
  final StatementOpenDocument document;
  final Money amount;

  @override
  List<Object?> get props => [document, amount];
}

/// One branch, one party, one currency, one document kind. The server still
/// validates remaining due and consumes advances across branches atomically.
class StatementAdvanceApplication {
  const StatementAdvanceApplication({
    required this.partyId,
    required this.currencyId,
    required this.allocations,
    required this.date,
  });

  final int partyId, currencyId;
  final DateTime date;
  final List<StatementAllocation> allocations;

  Money get total => Money.sum(currencyId, allocations.map((a) => a.amount));

  /// Preview of invoice remainders, not of cross-branch advance consumption.
  Money get documentsRemainingAfter => Money.sum(
    currencyId,
    allocations.map((a) => a.document.remaining - a.amount),
  );

  bool isValid(Set<int> operableBranches) {
    if (allocations.isEmpty) return false;
    final first = allocations.first.document;
    if (!operableBranches.contains(first.branchId) ||
        !const {'SALE', 'PURCHASE'}.contains(first.kind))
      return false;
    final seen = <int>{};
    for (final allocation in allocations) {
      final doc = allocation.document;
      final amount = allocation.amount;
      if (doc.partyId != partyId ||
          doc.branchId != first.branchId ||
          doc.kind != first.kind ||
          doc.remaining.currencyId != currencyId ||
          amount.currencyId != currencyId ||
          !amount.isPositive ||
          amount > doc.remaining ||
          amount.amount.scale > 4 ||
          !seen.add(doc.id))
        return false;
    }
    return true;
  }
}
