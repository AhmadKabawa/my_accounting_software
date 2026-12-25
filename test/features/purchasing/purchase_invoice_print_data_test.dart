import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoice_print_remote.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/printing/purchase_invoice_print_composer.dart';

void main() {
  test('historical amount and timestamp use server data, not a live rate', () {
    final data = PurchaseInvoicePrintRemote.parse({
      'invoice_id': 1, 'invoice_number': 'A', 'invoice_date': '2026-01-01',
      'supplier': 'Supplier', 'currency_id': 2, 'subtotal': '1550',
      'discount': '0', 'tax': '0', 'total_amount': '1550',
      'items': [{'product':'Item','sku':'SKU','quantity':'1','unit_cost':'1550','total_cost':'1550'}],
      'totals': [{'currency_id':1,'amount':'10.1974','approximate':true,'rate_at':'2026-01-01T12:00:00Z'}],
      'currencies': [
        {'id':1,'code':'USD','decimal_places':2},
        {'id':2,'code':'SYP','decimal_places':0},
      ],
      'selected_currency_ids': [1],
    });
    final doc = PurchaseInvoicePrintComposer.compose(data,
      title:'Invoice',missingRate:'Missing rate',unknownRateTime:'Unknown time');
    expect(doc.issues,isEmpty);
    expect(data.total.toPlainString(),'1550');
    final total = PrintMoneyValue(data.totals.single.money!,data.currencies[1]!,
      approximate:true,rateAt:data.totals.single.rateAt);
    expect(total.formatForPrint(),contains('10.20'));
    expect(total.formatForPrint(),contains('2026-01-01T12:00:00Z'));
  });
}
