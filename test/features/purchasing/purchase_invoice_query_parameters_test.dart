import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoice_query_parameters.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';

void main() {
  test('combines independent status filters, dates, supplier and branch', () {
    final params = PurchaseInvoiceQueryParameters.build(
      PurchaseInvoiceListQuery(
        documentStatus: PurchaseInvoiceStatus.posted,
        paymentStatus: PurchaseInvoicePaymentStatus.partial,
        supplierId: 7,
        branchId: 2,
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 19),
      ),
    );
    expect(params['doc_status'], 'eq.POSTED');
    expect(params['payment_status'], 'eq.PARTIAL');
    expect(params['supplier_id'], 'eq.7');
    expect(params['branch_id'], 'eq.2');
    expect(
      params['and'],
      '(invoice_date.gte.2026-12-01,invoice_date.lte.2026-12-19)',
    );
  });

  test('numeric search checks both supplier number and system ID', () {
    final params = PurchaseInvoiceQueryParameters.build(
      const PurchaseInvoiceListQuery(search: '123'),
    );
    expect(params['or'], '(invoice_number.ilike."*123*",id.eq.123)');
  });

  test('quotes and escapes literal supplier number search', () {
    const search = 'AB%_,"';
    final params = PurchaseInvoiceQueryParameters.build(
      const PurchaseInvoiceListQuery(search: search),
    );
    final escaped = PostgrestValue.escapeLike(search);
    expect(params['or'], '(invoice_number.ilike."*$escaped*")');
  });

  test('keeps all sort priorities in the requested order', () {
    final criteria = SortCriteria.of([
      const SortCriterion(
        PurchaseInvoiceSortField.dueDate,
        SortDirection.ascending,
      ),
      const SortCriterion(
        PurchaseInvoiceSortField.totalAmount,
        SortDirection.descending,
      ),
    ]);
    final query = const PurchaseInvoiceListQuery().withSort(criteria);
    expect(
      PurchaseInvoiceQueryParameters.build(query)['order'],
      'due_date.asc,total_amount.desc,id.desc',
    );
    expect(query.page, 1);
    expect(query.cleared().sort, criteria);
  });
}
