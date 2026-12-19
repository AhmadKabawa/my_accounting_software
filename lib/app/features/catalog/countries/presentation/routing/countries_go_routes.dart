import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_route_guard.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/routing/countries_routes.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/countries_screen.dart';

List<RouteBase> buildCountriesGoRoutes({
  required AccessCubit accessCubit,
  required bool Function() isAuthenticated,
}) => [
  GoRoute(
    path: CountriesRoutes.countries.path,
    name: CountriesRoutes.countries.name,
    redirect: (context, state) =>
        catalogAccessRedirect(accessCubit, isAuthenticated, context, state),
    pageBuilder: (context, state) =>
        const NoTransitionPage(child: CountriesScreen()),
  ),
];
