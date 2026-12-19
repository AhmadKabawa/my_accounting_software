import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class CostsRoutes {
  static const costs = RouteItem('/pricing/costs', 'pricing.costs');
  static const history = RouteItem(
    '/pricing/costs/history',
    'pricing.costs-history',
  );
  static const List<RouteItem> all = [costs, history];
}

export 'costs_go_routes.dart';
