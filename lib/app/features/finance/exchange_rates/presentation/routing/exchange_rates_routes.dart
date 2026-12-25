import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class ExchangeRatesRoutes {
  static const exchangeRates = RouteItem(
    '/finance/exchange-rates',
    'finance.exchange_rates',
  );

  static String get addLocation =>
      Uri(path: exchangeRates.path, queryParameters: {'add': '1'}).toString();

  static const List<RouteItem> all = [exchangeRates];
}
