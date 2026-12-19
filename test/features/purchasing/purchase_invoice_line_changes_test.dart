import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_line_changes.dart';

PurchaseInvoiceItem _item(int id) => PurchaseInvoiceItem(
  id: id,
  variantId: id + 10,
  warehouseId: 2,
  quantity: Decimal.one,
  unitCost: Money.parse('10', 1),
  discount: Money.zero(1),
  tax: Money.zero(1),
  totalCost: Money.parse('10', 1),
);

PurchaseInvoice _invoice({
  PurchaseInvoiceStatus status = PurchaseInvoiceStatus.draft,
}) => PurchaseInvoice(
  id: 1,
  supplierId: 1,
  branchId: 1,
  currencyId: 1,
  baseCurrencyId: 1,
  exchangeRate: Decimal.one,
  invoiceDate: DateTime(2026, 12, 19),
  subtotal: Money.parse('30', 1),
  discount: Money.zero(1),
  tax: Money.zero(1),
  total: Money.parse('30', 1),
  totalBase: Money.parse('30', 1),
  status: status,
  paymentStatus: PurchaseInvoicePaymentStatus.unpaid,
  items: [_item(1), _item(2), _item(3)],
);

PurchaseInvoiceLineDraft _line(int? id, {String quantity = '1'}) =>
    PurchaseInvoiceLineDraft(
      id: id,
      variantId: (id ?? 4) + 10,
      warehouseId: 2,
      quantity: Decimal.parse(quantity),
      unitCost: Money.parse('10', 1),
      discount: Money.zero(1),
      tax: Money.zero(1),
    );

PurchaseInvoiceDraft _draft(List<PurchaseInvoiceLineDraft> lines) =>
    PurchaseInvoiceDraft(
      supplierId: 1,
      branchId: 1,
      currencyId: 1,
      exchangeRate: Decimal.one,
      invoiceDate: DateTime(2026, 12, 19),
      invoiceDiscount: Money.zero(1),
      lines: lines,
    );

void main() {
  test('retains unchanged IDs and sends only new, changed and removed rows', () {
    final changes = PurchaseInvoiceLineChanges.between(
      _invoice(),
      _draft([_line(1), _line(2, quantity: '2'), _line(null)]),
    );
    expect(changes.updated.single.id, 2);
    expect(changes.added.single.id, isNull);
    expect(changes.removedIds, [3]);
  });

  test('unchanged draft creates no line mutations', () {
    final changes = PurchaseInvoiceLineChanges.between(
      _invoice(),
      _draft([_line(1), _line(2), _line(3)]),
    );
    expect(changes.updated, isEmpty);
    expect(changes.added, isEmpty);
    expect(changes.removedIds, isEmpty);
  });

  test('rejects line IDs belonging to a different document', () {
    expect(
      () => PurchaseInvoiceLineChanges.between(
        _invoice(),
        _draft([_line(10)]),
      ),
      throwsArgumentError,
    );
  });

  test('rejects duplicate line IDs', () {
    expect(_draft([_line(1), _line(1)]).validate, throwsArgumentError);
  });

  test('rejects changes to a posted invoice', () {
    expect(
      () => PurchaseInvoiceLineChanges.between(
        _invoice(status: PurchaseInvoiceStatus.posted),
        _draft([_line(1)]),
      ),
      throwsStateError,
    );
  });

  test('validates invoice discount before any persistence', () {
    final value = PurchaseInvoiceDraft(
      supplierId: 1,
      branchId: 1,
      currencyId: 1,
      exchangeRate: Decimal.one,
      invoiceDate: DateTime(2026, 12, 19),
      invoiceDiscount: Money.parse('11', 1),
      lines: [_line(null)],
    );
    expect(value.validate, throwsArgumentError);
  });
}
