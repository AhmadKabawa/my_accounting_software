import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_amounts.dart';

/// Non-authoritative presentation totals, using each currency's own rounding.
/// Persisted totals and inventory valuation come exclusively from the database.
class PurchaseInvoicePreview extends Equatable {
  const PurchaseInvoicePreview({
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.totalBase,
  });

  factory PurchaseInvoicePreview.fromTotals({
    required PurchaseInvoiceTotals amounts,
    required MoneyRounding invoiceRounding,
    required int baseCurrencyId,
    required MoneyRounding baseRounding,
    required Decimal rateToBase,
  }) {
    if (rateToBase <= Decimal.zero) {
      throw ArgumentError('Exchange rate must be positive');
    }
    final sameCurrency = amounts.total.currencyId == baseCurrencyId;
    if (sameCurrency && rateToBase != Decimal.one) {
      throw ArgumentError('Same-currency rate must be one');
    }
    final base = sameCurrency
        ? amounts.total
        : amounts.total.convert(rate: rateToBase, toCurrencyId: baseCurrencyId);
    return PurchaseInvoicePreview(
      subtotal: amounts.subtotal.rounded(invoiceRounding),
      discount: (amounts.lineDiscount + amounts.invoiceDiscount).rounded(
        invoiceRounding,
      ),
      tax: amounts.tax.rounded(invoiceRounding),
      total: amounts.total.rounded(invoiceRounding),
      totalBase: base.rounded(baseRounding),
    );
  }

  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money total;
  final Money totalBase;

  @override
  List<Object?> get props => [subtotal, discount, tax, total, totalBase];
}
