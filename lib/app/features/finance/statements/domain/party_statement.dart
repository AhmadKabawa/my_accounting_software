import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:equatable/equatable.dart';

enum StatementSort { date, amount }

class StatementCurrency extends Equatable {
  const StatementCurrency(this.id, this.code, this.scale);
  final int id, scale;
  final String code;

  CurrencyDisplay get display =>
      CurrencyDisplay(currencyId: id, decimalPlaces: scale, label: code);

  @override
  List<Object?> get props => [id, code, scale];
}

class StatementParty extends Equatable {
  const StatementParty({
    required this.id,
    required this.name,
    required this.customer,
    required this.supplier,
    required this.employee,
    this.phone,
  });

  final int id;
  final String name;
  final String? phone;
  final bool customer, supplier, employee;

  @override
  List<Object?> get props => [id, name, phone, customer, supplier, employee];
}

/// An inclusive calendar-date period, represented by exclusive upper bound.
class StatementPeriod extends Equatable {
  StatementPeriod(DateTime from, DateTime through)
    : start = DateTime(from.year, from.month, from.day),
      until = DateTime(through.year, through.month, through.day + 1) {
    if (!start.isBefore(until)) throw ArgumentError('Invalid statement period');
  }

  factory StatementPeriod.thisMonth(DateTime now) => StatementPeriod(
    DateTime(now.year, now.month),
    DateTime(now.year, now.month + 1, 0),
  );

  final DateTime start, until;
  DateTime get through => DateTime(until.year, until.month, until.day - 1);

  @override
  List<Object?> get props => [start, until];
}

class LedgerEntry extends Equatable {
  const LedgerEntry({
    required this.id,
    required this.date,
    required this.type,
    required this.debit,
    required this.credit,
    this.sourceType,
    this.sourceId,
    this.documentNumber,
  });

  final int id;
  final DateTime date;
  final String type;
  final Money debit, credit;
  final String? sourceType, documentNumber;
  final int? sourceId;

  Money get delta => debit - credit;
  Money get absoluteAmount => delta.abs();

  LedgerEntry withDocument(String? number) => LedgerEntry(
    id: id,
    date: date,
    type: type,
    debit: debit,
    credit: credit,
    sourceType: sourceType,
    sourceId: sourceId,
    documentNumber: number,
  );

  @override
  List<Object?> get props => [
    id,
    date,
    type,
    debit,
    credit,
    sourceType,
    sourceId,
    documentNumber,
  ];
}

class StatementMovement extends Equatable {
  const StatementMovement(this.entry, this.running);
  final LedgerEntry entry;
  final Money running;

  @override
  List<Object?> get props => [entry, running];
}

/// A-76: debit minus credit, positive = owed to us, negative = owed to party.
/// Calculated from all RLS-visible entries through the period end, not from
/// open documents, advances or the visible page.
class StatementTotals extends Equatable {
  const StatementTotals({
    required this.opening,
    required this.debit,
    required this.credit,
    required this.closing,
    required this.movements,
  });

  final Money opening, debit, credit, closing;
  final List<StatementMovement> movements;

  static int chronological(LedgerEntry a, LedgerEntry b) {
    final date = a.date.compareTo(b.date);
    return date == 0 ? a.id.compareTo(b.id) : date;
  }

  factory StatementTotals.calculate({
    required int currencyId,
    required StatementPeriod period,
    required Iterable<LedgerEntry> entries,
  }) {
    final ordered = entries.toList()..sort(chronological);
    var opening = Money.zero(currencyId);
    var running = opening;
    var debit = opening;
    var credit = opening;
    final movements = <StatementMovement>[];
    final seen = <int>{};
    for (final entry in ordered) {
      if (!seen.add(entry.id)) throw ArgumentError('Duplicate ledger entry');
      if (!entry.date.isBefore(period.until)) continue;
      // Money rejects mismatched currencies rather than mixing totals.
      running += entry.delta;
      if (entry.date.isBefore(period.start)) {
        opening = running;
        continue;
      }
      debit += entry.debit;
      credit += entry.credit;
      movements.add(StatementMovement(entry, running));
    }
    return StatementTotals(
      opening: opening,
      debit: debit,
      credit: credit,
      closing: running,
      movements: List.unmodifiable(movements),
    );
  }

  bool showRunning({
    required StatementSort sort,
    required bool ascending,
    String? type,
    String search = '',
  }) =>
      sort == StatementSort.date &&
      ascending &&
      type == null &&
      search.trim().isEmpty;

  List<StatementMovement> filter({
    required StatementSort sort,
    required bool ascending,
    String? type,
    String search = '',
  }) {
    final term = search.trim().toLowerCase();
    final rows = movements.where((row) {
      final entry = row.entry;
      return (type == null || entry.type == type) &&
          (term.isEmpty ||
              (entry.documentNumber?.toLowerCase().contains(term) ?? false));
    }).toList();
    rows.sort((a, b) {
      var order = sort == StatementSort.amount
          ? a.entry.absoluteAmount.compareTo(b.entry.absoluteAmount)
          : chronological(a.entry, b.entry);
      if (order == 0) order = chronological(a.entry, b.entry);
      return ascending ? order : -order;
    });
    return List.unmodifiable(rows);
  }

  @override
  List<Object?> get props => [opening, debit, credit, closing, movements];
}
