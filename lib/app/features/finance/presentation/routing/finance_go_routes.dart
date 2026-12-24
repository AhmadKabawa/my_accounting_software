import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_go_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_go_routes.dart';

List<RouteBase> buildFinanceGoRoutes() => [
  GoRoute(
    path: FinanceRoutes.overview.path,
    name: FinanceRoutes.overview.name,
    builder: (_, _) => const FinanceOverviewScreen(),
  ),
  ...buildCurrenciesGoRoutes(),
  ...buildExchangeRatesGoRoutes(),
];
