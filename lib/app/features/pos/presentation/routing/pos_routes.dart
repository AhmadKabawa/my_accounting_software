import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PosRoutes {
  static const home = RouteItem('/pos', 'pos');
  static const sale = RouteItem('/pos/sale', 'posSale');
  static const shiftExpenses = RouteItem(
    '/pos/shift-expenses/:id',
    'posShiftExpenses',
  );
  static String expensesFor(int session) => '/pos/shift-expenses/$session';
}
