import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_draft_line_scope.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';

PurchaseInvoiceItem _item(
  int id,
  int product,
  int warehouse, {
  bool showCost = true,
}) => PurchaseInvoiceItem(
  id: id,
  variantId: id + 10,
  productId: product,
  warehouseId: warehouse,
  quantity: Decimal.one,
  unitCost: showCost ? Money.parse('20', 1) : null,
  discount: Money.zero(1),
  tax: Money.zero(1),
  totalCost: null,
);

PurchaseInvoice _invoice(List<PurchaseInvoiceItem> items) => PurchaseInvoice(
  id: 8,
  supplierId: 7,
  branchId: 3,
  currencyId: 1,
  baseCurrencyId: 1,
  exchangeRate: Decimal.one,
  invoiceDate: DateTime(2026, 12, 21),
  subtotal: Money.parse('60', 1),
  discount: Money.parse('2', 1),
  tax: Money.zero(1),
  total: Money.parse('58', 1),
  totalBase: Money.parse('58', 1),
  status: PurchaseInvoiceStatus.draft,
  paymentStatus: PurchaseInvoicePaymentStatus.unpaid,
  invoiceNumber: 'SUP-8',
  items: items,
);

void main() {
  const scope = PurchaseDraftLineScope(5, 6);

  test('replacement sends every untouched warehouse and product line', () {
    final invoice = _invoice([_item(1, 5, 6), _item(2, 5, 7), _item(3, 9, 6)]);
    final original = scope.existing(invoice).single;
    final changed = PurchaseInvoiceLineDraft(
      id: original.id,
      variantId: original.variantId,
      warehouseId: original.warehouseId,
      quantity: Decimal.parse('4'),
      unitCost: original.unitCost,
      discount: original.discount,
      tax: original.tax,
    );
    final draft = scope.replace(invoice, [changed]);

    expect(draft.invoiceNumber, invoice.invoiceNumber);
    expect(draft.invoiceDiscount, invoice.discount);
    expect(draft.lines.map((line) => line.id), [2, 3, 1]);
    expect(draft.lines.map((line) => line.quantity.toString()), [
      '1',
      '1',
      '4',
    ]);
  });

  test('a hidden cost on a retained line prevents a destructive save', () {
    final invoice = _invoice([_item(1, 5, 6), _item(2, 5, 7, showCost: false)]);
    expect(
      () => scope.replace(invoice, scope.existing(invoice)),
      throwsArgumentError,
    );
  });

  test('cannot remove the only remaining line of a draft', () {
    final invoice = _invoice([_item(1, 5, 6)]);
    expect(() => scope.replace(invoice, []), throwsArgumentError);
  });

  test(
    'keeps variants outside the active matrix even in the same warehouse',
    () {
      final invoice = _invoice([_item(1, 5, 6), _item(2, 5, 6)]);
      final result = scope.replace(invoice, [], editableVariantIds: {11});
      expect(result.lines.single.id, 2);
    },
  );
}
