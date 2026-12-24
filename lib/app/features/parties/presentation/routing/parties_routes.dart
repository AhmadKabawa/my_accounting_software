import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PartiesRoutes {
  static const overview = RouteItem('/parties', 'parties.overview');
  static const suppliers = RouteItem('/parties/suppliers', 'parties.suppliers');
  static const newSupplier =
      RouteItem('/parties/suppliers/new', 'parties.newSupplier');
  static const supplierDetails =
      RouteItem('/parties/suppliers/:id', 'parties.supplierDetails');
  static const customers = RouteItem('/parties/customers', 'parties.customers');
  static const newCustomer =
      RouteItem('/parties/customers/new', 'parties.newCustomer');
  static const customerDetails =
      RouteItem('/parties/customers/:id', 'parties.customerDetails');

  static const all = <RouteItem>[overview, suppliers, customers];
  static const forms = <RouteItem>[
    newSupplier, supplierDetails, newCustomer, customerDetails,
  ];
}
