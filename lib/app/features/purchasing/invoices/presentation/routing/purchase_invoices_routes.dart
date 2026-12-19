import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PurchaseInvoicesRoutes {
  static const list = RouteItem(
    '/purchasing/invoices',
    'purchasing.invoices',
  );

  static const detail = RouteItem(
    '/purchasing/invoices/:id',
    'purchasing.invoices.detail',
  );

  static String detailPath(int id) => '${list.path}/$id';
}
