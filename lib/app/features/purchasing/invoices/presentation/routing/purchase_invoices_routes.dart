import 'package:flutter/widgets.dart';
import '../widgets/purchase_supplier_filter_field.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PurchaseInvoicesRoutes {
  static const overview = RouteItem('/purchasing', 'purchasing.overview');
  static const list = RouteItem('/purchasing/invoices', 'purchasing.invoices');

  static const all = <RouteItem>[overview, list];

  static const create = RouteItem(
    '/purchasing/invoices/new',
    'purchasing.invoices.new',
  );

  static const edit = RouteItem(
    '/purchasing/invoices/:id/edit',
    'purchasing.invoices.edit',
  );

  static const detail = RouteItem(
    '/purchasing/invoices/:id',
    'purchasing.invoices.detail',
  );

  static Widget supplierFilter({
    required int? supplierId,
    required String? supplierName,
    required ValueChanged<int?> onChanged,
  }) => PurchaseSupplierFilterField(
    supplierId: supplierId,
    supplierName: supplierName,
    onChanged: (supplier) => onChanged(supplier?.id),
  );

  static String copyPath(int id) =>
      Uri(path: create.path, queryParameters: {'copyFrom': '$id'}).toString();

  static String editPath(int id) => '${detailPath(id)}/edit';

  static String detailPath(int id) => '${list.path}/$id';
}
