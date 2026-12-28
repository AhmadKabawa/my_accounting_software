import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

enum JournalStatus { draft, posted, reversed }
enum PeriodStatus { open, closed, locked }
enum LedgerSort { date, number, name }

class JournalEntry extends Equatable {
  const JournalEntry({
    required this.id, required this.number, required this.date,
    required this.periodId, required this.status, this.periodName,
    this.branchId, this.branchName, this.description, this.sourceType,
    this.sourceId, this.reversalOfId,
  });
  final int id, periodId;
  final String number;
  final DateTime date;
  final JournalStatus status;
  final int? branchId, sourceId, reversalOfId;
  final String? periodName, branchName, description, sourceType;

  @override
  List<Object?> get props => [id, number, date, periodId, status, periodName,
    branchId, branchName, description, sourceType, sourceId, reversalOfId];
}

enum ReversalBlock { status, reversal, source, branch, ambiguous }

ReversalBlock? reversalBlock(JournalEntry row, {
  required bool canOperateBranch, bool ambiguous = false,
}) {
  if (ambiguous) return ReversalBlock.ambiguous;
  if (row.sourceId != null) return ReversalBlock.source;
  if (row.reversalOfId != null) return ReversalBlock.reversal;
  if (row.status != JournalStatus.posted) return ReversalBlock.status;
  if (!canOperateBranch) return ReversalBlock.branch;
  return null;
}

class JournalLine extends Equatable {
  const JournalLine({
    required this.id, required this.currencyId, required this.debit,
    required this.credit, required this.rate, required this.debitBase,
    required this.creditBase, this.accountCode, this.accountName,
    this.partyName, this.hasParty = false, this.currency,
  });
  final int id, currencyId;
  final String? accountCode, accountName, partyName;
  final bool hasParty;
  final CurrencyDisplay? currency;
  final Decimal debit, credit, rate, debitBase, creditBase;

  @override
  List<Object?> get props => [id, currencyId, accountCode, accountName,
    partyName, hasParty, currency, debit, credit, rate, debitBase, creditBase];
}

class JournalDetail extends Equatable {
  const JournalDetail({
    required this.entry, required this.lines, required this.baseCurrency,
    this.original, this.reversal,
  });
  final JournalEntry entry;
  final List<JournalLine> lines;
  final CurrencyDisplay? baseCurrency;
  final JournalEntry? original, reversal;
  Decimal get totalDebit => lines.fold(Decimal.zero, (sum, line) => sum + line.debitBase);
  Decimal get totalCredit => lines.fold(Decimal.zero, (sum, line) => sum + line.creditBase);
  @override
  List<Object?> get props => [entry, lines, baseCurrency, original, reversal];
}

class FiscalPeriod extends Equatable {
  const FiscalPeriod({
    required this.id, required this.label, required this.start,
    required this.end, required this.status, this.closedByName,
    this.closedAt, this.hasCloser = false,
  });
  final int id;
  final String label;
  final DateTime start, end;
  final PeriodStatus status;
  final DateTime? closedAt;
  final String? closedByName;
  final bool hasCloser;

  @override
  List<Object?> get props => [id, label, start, end, status, closedByName, closedAt, hasCloser];
}

bool canTransition(PeriodStatus from, PeriodStatus to) => switch ((from, to)) {
  (PeriodStatus.open, PeriodStatus.closed) ||
  (PeriodStatus.closed, PeriodStatus.open) ||
  (PeriodStatus.closed, PeriodStatus.locked) => true,
  _ => false,
};

class PeriodCounts {
  const PeriodCounts(this.draft, this.posted, this.reversed);
  final int? draft, posted, reversed;
}

const journalSourceTypes = [
  'SALE', 'SALES_RETURN', 'PURCHASE', 'PURCHASE_RETURN', 'PAYMENT',
  'EXPENSE', 'BALANCE_ADJ', 'STOCK_ADJ', 'TRANSFER_SHIP',
  'TRANSFER_RECEIVE', 'MONEY_TRANSFER', 'CASH_RECON',
  'OPENING_CASH', 'OPENING_PARTY', 'OPENING_STOCK', 'YEAR_CLOSE',
];
