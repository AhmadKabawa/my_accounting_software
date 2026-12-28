import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:go_router/go_router.dart';
import '../accounting_cubit.dart';
import '../accounting_screen.dart';
import 'accounting_routes.dart';

List<RouteBase> buildAccountingGoRoutes() => [
  for (final route in AccountingRoutes.all)
    GoRoute(
      path: route.path,
      name: route.name,
      builder: (_, state) => AccountingScreen(
        mapping: route == AccountingRoutes.mapping,
        query: state.uri.queryParameters,
        createCubit: () => sl<AccountingCubit>(),
      ),
    ),
];
