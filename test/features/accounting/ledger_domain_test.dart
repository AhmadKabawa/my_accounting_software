import 'package:accounting_software/app/features/accounting/data/ledger_remote.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_models.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_query.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

JournalEntry journal({
  JournalStatus status = JournalStatus.posted,
  int? sourceId, String? sourceType, int? reversal, int? branch,
}) => JournalEntry(id: 7, number: 'J-7', date: DateTime(2026, 1, 1),
  periodId: 3, status: status, sourceId: sourceId, sourceType: sourceType,
  reversalOfId: reversal, branchId: branch, branchName: 'Main', periodName: 'January');

FiscalPeriod period([PeriodStatus status = PeriodStatus.open]) => FiscalPeriod(
  id: 3, label: 'January 2026', start: DateTime(2026, 1, 1),
  end: DateTime(2026, 1, 31), status: status,
);

void main() {
  test('journal query round-trips all filter state and stable server order', () {
    final query = LedgerQuery.fromUri({
      'q': 'invoice', 'status': 'POSTED', 'period': '3', 'branch': 'global',
      'source': 'SALE', 'from': '2026-01-01', 'to': '2026-02-01',
      'sort': 'number', 'asc': '1',
    }, LedgerKind.journal);
    expect(LedgerQuery.fromUri(query.parameters, LedgerKind.journal), query);
    final params = LedgerRemote.parameters(query, LedgerKind.journal);
    expect(params['order'], 'entry_number.asc,id.asc');
    expect(params['branch_id'], 'is.null');
    expect(params['fiscal_period_id'], 'eq.3');
    expect(params['source_type'], 'eq.SALE');
    expect(params['status'], 'eq.POSTED');
    expect(params['and'], '(entry_date.gte.2026-01-01,entry_date.lte.2026-02-01)');
    expect(params['or'], contains('entry_number.ilike'));
    expect(params['or'], contains('description.ilike'));
    expect(query.copyWith(status: null).status, isNull);
    expect(query.cleared().hasActiveFilters, isFalse);
  });

  test('period year uses half-open calendar bounds, stable order and status', () {
    final query = LedgerQuery.fromUri({'year': '2026', 'status': 'LOCKED', 'sort': 'name'}, LedgerKind.period);
    final params = LedgerRemote.parameters(query, LedgerKind.period);
    expect(params['order'], 'name.desc,id.asc');
    expect(params['and'], '(start_date.gte.2026-01-01,start_date.lt.2027-01-01)');
    expect(params['status'], 'eq.LOCKED');
    expect(LedgerQuery.fromUri({'year': '-1', 'status': 'POSTED'}, LedgerKind.period).hasActiveFilters, isFalse);
  });

  test('reversal only for standalone posted originals in operation scope', () {
    expect(reversalBlock(journal(), canOperateBranch: true), isNull);
    expect(reversalBlock(journal(status: JournalStatus.draft), canOperateBranch: true), ReversalBlock.status);
    expect(reversalBlock(journal(status: JournalStatus.reversed), canOperateBranch: true), ReversalBlock.status);
    expect(reversalBlock(journal(sourceId: 2), canOperateBranch: true), ReversalBlock.source);
    expect(reversalBlock(journal(reversal: 2), canOperateBranch: true), ReversalBlock.reversal);
    expect(reversalBlock(journal(), canOperateBranch: false), ReversalBlock.branch);
    expect(reversalBlock(journal(), canOperateBranch: true, ambiguous: true), ReversalBlock.ambiguous);
  });

  test('period transition matrix permits only the three contractual edges', () {
    final allowed = {
      (PeriodStatus.open, PeriodStatus.closed),
      (PeriodStatus.closed, PeriodStatus.open),
      (PeriodStatus.closed, PeriodStatus.locked),
    };
    for (final from in PeriodStatus.values) {
      for (final to in PeriodStatus.values) {
        expect(canTransition(from, to), allowed.contains((from, to)));
      }
    }
  });

  test('base totals remain exact across original currencies', () {
    final detail = JournalDetail(entry: journal(), baseCurrency: null, lines: [
      JournalLine(id: 1, currencyId: 1, debit: Decimal.parse('0.1'), credit: Decimal.zero,
        rate: Decimal.one, debitBase: Decimal.parse('0.1'), creditBase: Decimal.zero),
      JournalLine(id: 2, currencyId: 2, debit: Decimal.parse('0.1'), credit: Decimal.zero,
        rate: Decimal.parse('2'), debitBase: Decimal.parse('0.2'), creditBase: Decimal.zero),
    ]);
    expect(detail.totalDebit, Decimal.parse('0.3'));
    expect(detail.totalCredit, Decimal.zero);
  });
}
