import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class BanksRoutes {
  static const banks = RouteItem('/finance/banks', 'finance.banks');
  static const accounts = RouteItem(
    '/finance/banks/:id/accounts', 'finance.banks.accounts',
  );
  static const all = <RouteItem>[banks, accounts];
}

