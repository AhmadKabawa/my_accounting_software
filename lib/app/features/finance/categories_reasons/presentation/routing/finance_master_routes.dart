import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class FinanceMasterRoutes {
  static const categoriesReasons = RouteItem('/finance/categories-reasons', 'finance.categories-reasons');
  static const all = <RouteItem>[categoriesReasons];
}
