import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_amounts.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_preview.dart';

PurchaseInvoiceTotals _totals() => PurchaseInvoiceAmounts.calculateInvoice(
  currencyId: 1,
  lines: [
    PurchaseInvoiceLineInput(
      quantity: Decimal.one,
      unitCost: Money.parse('10.03', 1),
      discount: Money.zero(1),
      tax: Money.zero(1),
    ),
  ],
  invoiceDiscount: Money.zero(1),
);

void main() {
  test('invoice and base preview use independent currency rounding', () {
    final preview = PurchaseInvoicePreview.fromTotals(
      amounts: _totals(),
      invoiceRounding: MoneyRounding(
        decimalPlaces: 2,
        roundingIncrement: Decimal.parse('0.05'),
      ),
      baseCurrencyId: 2,
      baseRounding: MoneyRounding(decimalPlaces: 0),
      rateToBase: Decimal.parse('12.5'),
    );
    expect(preview.total, Money.parse('10.05', 1));
    expect(preview.totalBase, Money.parse('125', 2));
    expect(_totals().total, Money.parse('10.03', 1));
  });

  test('base currency rate must be one when invoice is already in base', () {
    expect(
      () => PurchaseInvoicePreview.fromTotals(
        amounts: _totals(),
        invoiceRounding: MoneyRounding(decimalPlaces: 2),
        baseCurrencyId: 1,
        baseRounding: MoneyRounding(decimalPlaces: 2),
        rateToBase: Decimal.parse('2'),
      ),
      throwsArgumentError,
    );
  });
}
