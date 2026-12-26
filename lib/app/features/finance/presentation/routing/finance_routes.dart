import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class FinanceRoutes {
  static const expenses = RouteItem('/finance/expenses', 'finance.expenses');
  static const expenseReview = RouteItem('/finance/expenses/review', 'finance.expenseReview');
  static const expenseDetail = RouteItem('/finance/expenses/:id', 'finance.expenseDetail');
  static const deferredExpenses = RouteItem(
    '/finance/deferred-expenses',
    'finance.deferredExpenses',
  );
  static const revaluation = RouteItem(
    '/finance/fx-revaluation',
    'finance.revaluation',
  );
  static const payroll = RouteItem('/finance/payroll', 'finance.payroll');
  static const overview = RouteItem('/finance', 'finance.overview');
}
