import 'package:accounting_software/app/core/access/permission.dart';

import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class SalesRoutes {
  static const list = RouteItem('/sales', 'sales.history');
  static const returnDetail = RouteItem(
    '/sales/returns/:id',
    'sales.return.detail',
  );
  static const invoiceDetail = RouteItem('/sales/:id', 'sales.invoice.detail');
  static const returnInvoice = RouteItem(
    '/sales/:id/return',
    'sales.invoice.return',
  );
  static const view = Permission('sales.view');
  static const operate = Permission('sales.return');

  static String invoice(int id) => '/sales/$id';
  static String createReturn(int id) => '/sales/$id/return';
  static String postedReturn(int id) => '/sales/returns/$id';
}
