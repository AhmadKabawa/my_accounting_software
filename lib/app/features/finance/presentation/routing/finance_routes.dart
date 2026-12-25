import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class FinanceRoutes {
  static const deferredExpenses = RouteItem(
    '/finance/deferred-expenses',
    'finance.deferredExpenses',
  );
  static const revaluation = RouteItem(
    '/finance/fx-revaluation',
    'finance.revaluation',
  );
  static const overview = RouteItem('/finance', 'finance.overview');
}
