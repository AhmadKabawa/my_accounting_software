import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class FinancialAccountsRoutes {
  static const accounts = RouteItem('/finance/accounts', 'finance.accounts');
  static const all = <RouteItem>[accounts];
}

