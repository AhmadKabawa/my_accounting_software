import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class ExchangeRatesRoutes {
  static const exchangeRates = RouteItem(
    '/finance/exchange-rates',
    'finance.exchange_rates',
  );

  static const List<RouteItem> all = [exchangeRates];
}
