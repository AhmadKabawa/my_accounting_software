import 'package:accounting_software/app/core/access/permission.dart';

abstract final class SalesRoutes {
  static const list = '/sales';
  static const returnDetail = '/sales/returns/:id';
  static const invoiceDetail = '/sales/:id';
  static const returnInvoice = '/sales/:id/return';
  static const view = Permission('sales.view');
  static const operate = Permission('sales.return');

  static String invoice(int id) => '/sales/$id';
  static String createReturn(int id) => '/sales/$id/return';
  static String postedReturn(int id) => '/sales/returns/$id';
}
