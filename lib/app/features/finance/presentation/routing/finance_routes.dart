import 'package:accounting_software/app/features/finance/payments/presentation/pages/receipt_payment_dialog.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class FinanceRoutes {
  static const choosePayment = chooseReceiptPayment;
  static String supplierPayment(int branch, int supplier, int invoice) =>
      '/finance/payments/new?branch=$branch&supplier=$supplier&invoice=$invoice';
  static String openNewPayment({
    required int branch,
    required bool customer,
    int? partyId,
  }) => Uri(
    path: newPayment.path,
    queryParameters: {
      'branch': '$branch',
      'type': customer ? 'customerReceipt' : 'supplierPayment',
      if (partyId != null) 'party': '$partyId',
    },
  ).toString();

  static const expenses = RouteItem('/finance/expenses', 'finance.expenses');
  static const expenseReview = RouteItem(
    '/finance/expenses/review',
    'finance.expenseReview',
  );
  static const expenseDetail = RouteItem(
    '/finance/expenses/:id',
    'finance.expenseDetail',
  );
  static const deferredExpenses = RouteItem(
    '/finance/deferred-expenses',
    'finance.deferredExpenses',
  );
  static const revaluation = RouteItem(
    '/finance/fx-revaluation',
    'finance.revaluation',
  );
  static const payments = RouteItem('/finance/payments', 'finance.payments');
  static const newPayment = RouteItem(
    '/finance/payments/new',
    'finance.newPayment',
  );
  static const paymentDetail = RouteItem(
    '/finance/payments/:id',
    'finance.paymentDetail',
  );
  static const payroll = RouteItem('/finance/payroll', 'finance.payroll');
  static const overview = RouteItem('/finance', 'finance.overview');
}
