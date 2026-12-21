import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';

void main() {
  PurchaseInvoiceDraft valid() => PurchaseInvoiceDraft(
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
    expect(() => valid().validate(), returnsNormally);
  });

  test('requires lines and valid dates', () {
    final draft = valid();
    expect(
      () => PurchaseInvoiceDraft(
        supplierId: draft.supplierId,
        branchId: draft.branchId,
        currencyId: draft.currencyId,
        exchangeRate: draft.exchangeRate,
        invoiceDate: draft.invoiceDate,
        invoiceDiscount: draft.invoiceDiscount,
        lines: const [],
      ).validate(),
      throwsArgumentError,
    );
    expect(
      () => PurchaseInvoiceDraft(
        supplierId: draft.supplierId,
        branchId: draft.branchId,
        currencyId: draft.currencyId,
        exchangeRate: draft.exchangeRate,
        invoiceDate: DateTime(2026, 12, 20),
        dueDate: DateTime(2026, 12, 19),
        invoiceDiscount: draft.invoiceDiscount,
        lines: draft.lines,
      ).validate(),
      throwsArgumentError,
    );
  });

  test('accepts a valid line discount', () {
    final draft = valid();
    expect(
      () => PurchaseInvoiceDraft(
        supplierId: draft.supplierId,
        branchId: draft.branchId,
        currencyId: draft.currencyId,
        exchangeRate: draft.exchangeRate,
        invoiceDate: draft.invoiceDate,
        invoiceDiscount: Money.parse('1', 1),
        lines: [
          PurchaseInvoiceLineDraft(
            variantId: 10,
            warehouseId: 4,
            quantity: Decimal.one,
            unitCost: Money.parse('10', 1),
            discount: Money.parse('2', 1),
            tax: Money.parse('0.5', 1),
          ),
        ],
      ).validate(),
      returnsNormally,
    );
  });
}
