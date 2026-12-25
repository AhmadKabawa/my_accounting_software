import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_screen.dart';

List<RouteBase> buildExchangeRatesGoRoutes() => [
  GoRoute(
    path: ExchangeRatesRoutes.exchangeRates.path,
    name: ExchangeRatesRoutes.exchangeRates.name,
    pageBuilder: (context, state) => NoTransitionPage(
      child: ExchangeRatesScreen(
        openEditor: state.uri.queryParameters['add'] == '1',
      ),
    ),
  ),
];
