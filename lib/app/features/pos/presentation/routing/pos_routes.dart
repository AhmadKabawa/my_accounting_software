import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PosRoutes {
  static const home = RouteItem('/pos', 'pos');
  static const sale = RouteItem('/pos/sale', 'posSale');
}
