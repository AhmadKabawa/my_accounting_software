import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/purchase_invoices_endpoint.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';

abstract final class PurchaseInvoiceQueryParameters {
  static Map<String, String> build(PurchaseInvoiceListQuery query) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final exactId = int.tryParse(query.search.trim());
    final conditions = <String>[
      if (term.isNotEmpty) 'invoice_number.ilike."*$term*"',
      if (exactId != null && exactId > 0) 'id.eq.$exactId',
    ];
    return {
      'select': PurchaseInvoicesEndpoint.listSelect,
      'order': [
        for (final item in query.sort.criteria)
          '${item.field.column}.${item.ascending ? 'asc' : 'desc'}',
        'id.desc',
      ].join(','),
      if (conditions.isNotEmpty) 'or': '(${conditions.join(',')})',
      if (query.supplierId != null) 'supplier_id': 'eq.${query.supplierId}',
      if (query.branchId != null) 'branch_id': 'eq.${query.branchId}',
      if (query.dateFrom != null && query.dateTo != null)
        'and': '(invoice_date.gte.${date(query.dateFrom!)},'
            'invoice_date.lte.${date(query.dateTo!)})',
      if (query.dateFrom != null && query.dateTo == null)
        'invoice_date': 'gte.${date(query.dateFrom!)}',
      if (query.dateTo != null && query.dateFrom == null)
        'invoice_date': 'lte.${date(query.dateTo!)}',
      if (query.documentStatus case final PurchaseInvoiceStatus status)
        'doc_status': 'eq.${_documentStatus(status)}',
      if (query.paymentStatus case final PurchaseInvoicePaymentStatus status)
        'payment_status': 'eq.${_paymentStatus(status)}',
    };
  }

  static String _documentStatus(PurchaseInvoiceStatus status) =>
      switch (status) {
        PurchaseInvoiceStatus.draft => 'DRAFT',
        PurchaseInvoiceStatus.posted => 'POSTED',
        PurchaseInvoiceStatus.cancelled => 'CANCELLED',
      };

  static String _paymentStatus(PurchaseInvoicePaymentStatus status) =>
      switch (status) {
        PurchaseInvoicePaymentStatus.unpaid => 'UNPAID',
        PurchaseInvoicePaymentStatus.partial => 'PARTIAL',
        PurchaseInvoicePaymentStatus.paid => 'PAID',
      };

  static String date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
