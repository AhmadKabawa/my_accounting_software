import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/home/presentation/pages/home_screen.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

List<RouteBase> buildHomeGoRoutes({
  required DashboardPlanner planner,
  required DashboardRepository Function() repository,
  required List<RouteItem> registeredRoutes,
}) => [
  GoRoute(
    path: HomeRoutes.home.path,
    name: HomeRoutes.home.name,
    pageBuilder: (context, state) => NoTransitionPage(
      key: state.pageKey,
      child: HomeScreen(
        registeredRoutes: registeredRoutes,
        planner: planner,
        repository: repository,
      ),
    ),
  ),
];
