import 'package:accounting_software/app/core/network/api_end_points.dart';

import 'purchase_invoice_reference_endpoints.dart';

abstract final class PurchaseInvoicesEndpoint {
  static const invoices = AppEndpoint('/rest/v1/purchase_invoices');
  static const items = AppEndpoint('/rest/v1/purchase_invoice_items');

  /// Line costs are column-revoked on the table; this view returns them only
  /// to costs.view holders on an accessible branch.
  static const itemCosts = AppEndpoint('/rest/v1/v_purchase_items_costs');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const suppliers = AppEndpoint('/rest/v1/suppliers');
  static const exchangeRates = AppEndpoint('/rest/v1/exchange_rates');
  static const saveDraft = AppEndpoint(
    '/rest/v1/rpc/save_purchase_invoice_draft',
  );
  static const postInvoice = AppEndpoint('/rest/v1/rpc/post_purchase_invoice');
  static const purchaseFxRate = AppEndpoint(
    '/rest/v1/rpc/get_purchase_fx_rate',
  );

  static const listSelect =
      'id,supplier_id,branch_id,currency_id,exchange_rate,invoice_number,'
      'invoice_date,due_date,subtotal,discount,tax,total_amount,total_base,'
      'doc_status,payment_status,notes,posted_at,'
      'supplier:suppliers(company_name,supplier_code,party:parties(name)),'
      'currency:currencies(${PurchaseInvoiceReferenceEndpoints.currencySelect})';

  static const detailSelect =
      '$listSelect,exchange_rate_reason,purchase_invoice_items(id,purchase_invoice_id,variant_id,'
      'warehouse_id,quantity,discount,tax_rate_id,tax_amount,'
      'notes,variant:product_variants(variant_name,sku,product_id,products(name)))';

  static const detailSelectWithFx = '$detailSelect,fx_selection';
}
