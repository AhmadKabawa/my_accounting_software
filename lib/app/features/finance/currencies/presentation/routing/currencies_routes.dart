import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class CurrenciesRoutes {
  static const currencies = RouteItem(
    '/finance/currencies',
    'finance.currencies',
  );

  static const List<RouteItem> all = [currencies];
}
