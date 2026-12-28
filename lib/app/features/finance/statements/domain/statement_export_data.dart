import 'party_statement.dart';
import 'statement_query.dart';

final class StatementExportData {
  const StatementExportData({
    required this.query,
    required this.party,
    required this.currency,
    required this.totals,
    required this.rows,
  });

  final StatementQuery query;
  final StatementParty party;
  final StatementCurrency currency;
  final StatementTotals totals;
  final List<StatementMovement> rows;

  bool matches(StatementQuery current) =>
      query.copyWith(page: current.page, pageSize: current.pageSize) == current;
}
