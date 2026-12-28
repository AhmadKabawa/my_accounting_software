import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import '../localization/accounting_keys.dart';

abstract final class AccountingRoutes {
  static const chart = RouteItem('/accounting/chart', 'accounting.chart');
  static const mapping = RouteItem('/accounting/mapping', 'accounting.mapping');
  static const all = [chart, mapping];
  static const read = Permission(
    'accounting.view|accounting.manage|finance.view|finance.manage',
  );
  static const title = AccountingKeys.title;
  static const chartTitle = AccountingKeys.chart;
  static const chartDescription = AccountingKeys.chartDescription;
  static const mappingTitle = AccountingKeys.mapping;
  static const mappingDescription = AccountingKeys.mappingDescription;
}
