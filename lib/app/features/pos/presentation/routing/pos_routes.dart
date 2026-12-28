import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/core/access/permission.dart';

abstract final class PosRoutes {
  static const home = RouteItem('/pos', 'pos');
  static const sale = RouteItem('/pos/sale', 'posSale');
  static const shiftExpenses = RouteItem(
    '/pos/shift-expenses/:id',
    'posShiftExpenses',
  );
  static const history = RouteItem('/pos/shifts', 'posShiftHistory');
  static const historyDetail = RouteItem(
    '/pos/shifts/:id',
    'posShiftHistoryDetail',
  );
  static const historyRead = Permission(
    'pos.session|pos.manage|accounting.post',
  );
  static String historyFor(int session) => '/pos/shifts/$session';

  static String expensesFor(int session) => '/pos/shift-expenses/$session';
}
