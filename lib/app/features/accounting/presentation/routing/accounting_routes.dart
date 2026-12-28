import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import '../localization/accounting_keys.dart';
import '../localization/ledger_keys.dart';

abstract final class AccountingRoutes {
  static const chart = RouteItem('/accounting/chart', 'accounting.chart');
  static const mapping = RouteItem('/accounting/mapping', 'accounting.mapping');
  static const journal = RouteItem('/accounting/journal', 'accounting.journal');
  static const journalDetail = RouteItem('/accounting/journal/:id', 'accounting.journal.detail');
  static const periods = RouteItem('/accounting/periods', 'accounting.periods');
  static const all = [chart, mapping, journal, periods, journalDetail];
  static const journalRead = Permission('accounting.view|accounting.manage|accounting.post');
  static const periodRead = read;
  static const journalTitle = LedgerKeys.journal;
  static const journalDescription = LedgerKeys.journalDescription;
  static const periodsTitle = LedgerKeys.periods;
  static const periodsDescription = LedgerKeys.periodsDescription;
  static const read = Permission(
    'accounting.view|accounting.manage|finance.view|finance.manage',
  );
  static const title = AccountingKeys.title;
  static const chartTitle = AccountingKeys.chart;
  static const chartDescription = AccountingKeys.chartDescription;
  static const mappingTitle = AccountingKeys.mapping;
  static const mappingDescription = AccountingKeys.mappingDescription;
}
