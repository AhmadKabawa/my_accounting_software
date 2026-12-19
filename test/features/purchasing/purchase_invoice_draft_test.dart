import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';

void main() {
  PurchaseInvoiceDraft validDraft() => PurchaseInvoiceDraft(
    supplierId: 2,
    branchId: 3,
    currencyId: 1,
    exchangeRate: Decimal.one,
    invoiceDate: DateTime(2026, 12, 19),
    invoiceDiscount: Money.zero(1),
    lines: [
      PurchaseInvoiceLineDraft(
        variantId: 10,
        warehouseId: 4,
        quantity: Decimal.parse('2'),
        unitCost: Money.parse('5', 1),
        discount: Money.zero(1),
        tax: Money.zero(1),
      ),
    ],
  );

  test('accepts a complete positive-cost draft', () {
    expect(validDraft().validate, returnsNormally);
  });

  test('requires at least one line and valid dates', () {
    final empty = validDraft();
    expect(
      () => PurchaseInvoiceDraft(
        supplierId: empty.supplierId,
        branchId: empty.branchId,
        currencyId: empty.currencyId,
        exchangeRate: empty.exchangeRate,
        invoiceDate: empty.invoiceDate,
        invoiceDiscount: empty.invoiceDiscount,
        lines: const [],
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => PurchaseInvoiceDraft(
        supplierId: 2,
        branchId: 3,
        currencyId: 1,
        exchangeRate: Decimal.one,
        invoiceDate: DateTime(2026, 12, 20),
        dueDate: DateTime(2026, 12, 19),
        invoiceDiscount: Money.zero(1),
        lines: empty.lines,
      ).validate(),
      throwsArgumentError,
    );
  });
}
