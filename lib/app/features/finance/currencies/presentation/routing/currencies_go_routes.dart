import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/pages/currencies/currencies_screen.dart';

List<RouteBase> buildCurrenciesGoRoutes() => [
  GoRoute(
    path: CurrenciesRoutes.currencies.path,
    name: CurrenciesRoutes.currencies.name,
    pageBuilder: (context, state) =>
        const NoTransitionPage(child: CurrenciesScreen()),
  ),
];
