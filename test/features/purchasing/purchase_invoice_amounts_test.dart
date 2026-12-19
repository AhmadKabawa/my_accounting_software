import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_amounts.dart';

void main() {
  group('PurchaseInvoiceAmounts', () {
    test('calculates exact line and invoice totals', () {
      final line = PurchaseInvoiceLineInput(
        quantity: Decimal.parse('3'),
        unitCost: Money.parse('10.25', 1),
        discount: Money.parse('1.00', 1),
        tax: Money.parse('0.50', 1),
      );
      final result = PurchaseInvoiceAmounts.calculateInvoice(
        currencyId: 1,
        lines: [line],
        invoiceDiscount: Money.parse('0.25', 1),
      );
      expect(result.subtotal, Money.parse('30.75', 1));
      expect(result.lineDiscount, Money.parse('1.00', 1));
      expect(result.tax, Money.parse('0.50', 1));
      expect(result.total, Money.parse('30.00', 1));
    });

    test('rejects zero or negative quantity and cost', () {
      expect(
        () => PurchaseInvoiceAmounts.calculateLine(
          PurchaseInvoiceLineInput(
            quantity: Decimal.zero,
            unitCost: Money.parse('1', 1),
            discount: Money.zero(1),
            tax: Money.zero(1),
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => PurchaseInvoiceAmounts.calculateLine(
          PurchaseInvoiceLineInput(
            quantity: Decimal.one,
            unitCost: Money.zero(1),
            discount: Money.zero(1),
            tax: Money.zero(1),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects discounts above the line or invoice subtotal', () {
      expect(
        () => PurchaseInvoiceAmounts.calculateLine(
          PurchaseInvoiceLineInput(
            quantity: Decimal.one,
            unitCost: Money.parse('5', 1),
            discount: Money.parse('6', 1),
            tax: Money.zero(1),
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => PurchaseInvoiceAmounts.calculateInvoice(
          currencyId: 1,
          lines: [
            PurchaseInvoiceLineInput(
              quantity: Decimal.one,
              unitCost: Money.parse('5', 1),
              discount: Money.zero(1),
              tax: Money.zero(1),
            ),
          ],
          invoiceDiscount: Money.parse('6', 1),
        ),
        throwsArgumentError,
      );
    });
  });
}
