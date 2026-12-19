import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class CashboxesRoutes {
  static const cashboxes = RouteItem('/finance/cashboxes', 'finance.cashboxes');
  static const all = <RouteItem>[cashboxes];
}


