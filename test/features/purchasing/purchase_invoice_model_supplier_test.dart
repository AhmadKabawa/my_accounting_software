import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart';

Map<String, Object?> _invoice(Map<String, Object?> supplier) => {
  'id': 1,
  'supplier_id': 2,
  'branch_id': 3,
  'currency_id': 1,
  'exchange_rate': '1',
  'invoice_date': '2026-12-19',
  'subtotal': '10',
  'discount': '0',
  'tax': '0',
  'total_amount': '10',
  'total_base': '10',
  'doc_status': 'DRAFT',
  'payment_status': 'UNPAID',
  'supplier': supplier,
};

void main() {
  test('company name takes precedence when present', () {
    final model = PurchaseInvoiceModel.fromJson(
      _invoice({
        'company_name': ' Company ',
        'party': {'name': 'Party'},
        'supplier_code': 'S-01',
      }),
      baseCurrencyId: 1,
    );
    expect(model.invoice.supplierName, 'Company');
  });

  test('party name is displayed when company name is absent', () {
    final model = PurchaseInvoiceModel.fromJson(
      _invoice({
        'company_name': ' ',
        'party': {'name': 'Party'},
        'supplier_code': 'S-01',
      }),
      baseCurrencyId: 1,
    );
    expect(model.invoice.supplierName, 'Party');
  });

  test('supplier code is the fallback when names are absent', () {
    final model = PurchaseInvoiceModel.fromJson(
      _invoice({'supplier_code': 'S-01'}),
      baseCurrencyId: 1,
    );
    expect(model.invoice.supplierName, 'S-01');
  });
}
