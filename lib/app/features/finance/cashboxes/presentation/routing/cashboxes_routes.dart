import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class CashboxesRoutes {
  static const cashboxes = RouteItem('/finance/cashboxes', 'finance.cashboxes');
  static const currencies = RouteItem(
    '/finance/cashboxes/:id/currencies', 'finance.cashboxes.currencies',
  );
  static const all = <RouteItem>[cashboxes, currencies];
}


