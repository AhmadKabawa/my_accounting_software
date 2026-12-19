import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/costs/presentation/costs_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/costs_history_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_route_items.dart';

List<RouteBase> buildCostsGoRoutes() => [
  GoRoute(
    path: CostsRoutes.costs.path,
    name: CostsRoutes.costs.name,
    builder: (context, state) => const CostsScreen(),
  ),
  GoRoute(
    path: CostsRoutes.history.path,
    name: CostsRoutes.history.name,
    builder: (context, state) => const CostsHistoryScreen(),
  ),
];
