import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

/// One editable purchase line. All monetary values use the invoice currency.
class PurchaseInvoiceLineInput {
  const PurchaseInvoiceLineInput({
    required this.quantity,
    required this.unitCost,
    required this.discount,
    required this.tax,
  });

  final Decimal quantity;
  final Money unitCost;
  final Money discount;
  final Money tax;
}

class PurchaseInvoiceLineAmounts {
  const PurchaseInvoiceLineAmounts({
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
  });

  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money total;
}

class PurchaseInvoiceTotals {
  const PurchaseInvoiceTotals({
    required this.subtotal,
    required this.lineDiscount,
    required this.invoiceDiscount,
    required this.tax,
    required this.total,
  });

  final Money subtotal;
  final Money lineDiscount;
  final Money invoiceDiscount;
  final Money tax;
  final Money total;
}

/// Exact decimal calculations for the purchase editor; the server remains
/// authoritative for posting, stock valuation and weighted-average cost.
abstract final class PurchaseInvoiceAmounts {
  static PurchaseInvoiceLineAmounts calculateLine(
    PurchaseInvoiceLineInput input,
  ) {
    if (input.quantity <= Decimal.zero) {
      throw ArgumentError.value(input.quantity, 'quantity', 'must be positive');
    }
    if (!input.unitCost.isPositive) {
      throw ArgumentError.value(input.unitCost, 'unitCost', 'must be positive');
    }
    if (input.discount.isNegative || input.tax.isNegative) {
      throw ArgumentError('discount and tax must not be negative');
    }

    final subtotal = input.unitCost.times(input.quantity);
    if (input.discount > subtotal) {
      throw ArgumentError.value(input.discount, 'discount', 'exceeds subtotal');
    }
    final total = subtotal - input.discount + input.tax;
    return PurchaseInvoiceLineAmounts(
      subtotal: subtotal,
      discount: input.discount,
      tax: input.tax,
      total: total,
    );
  }

  static PurchaseInvoiceTotals calculateInvoice({
    required int currencyId,
    required Iterable<PurchaseInvoiceLineInput> lines,
    required Money invoiceDiscount,
  }) {
    if (invoiceDiscount.currencyId != currencyId || invoiceDiscount.isNegative) {
      throw ArgumentError.value(invoiceDiscount, 'invoiceDiscount');
    }

    var subtotal = Money.zero(currencyId);
    var lineDiscount = Money.zero(currencyId);
    var tax = Money.zero(currencyId);
    for (final line in lines) {
      if (line.unitCost.currencyId != currencyId ||
          line.discount.currencyId != currencyId ||
          line.tax.currencyId != currencyId) {
        throw CurrencyMismatchException(
          currencyId,
          line.unitCost.currencyId,
          'purchase invoice totals',
        );
      }
      final amounts = calculateLine(line);
      subtotal += amounts.subtotal;
      lineDiscount += amounts.discount;
      tax += amounts.tax;
    }

    final afterLineDiscount = subtotal - lineDiscount;
    if (invoiceDiscount > afterLineDiscount) {
      throw ArgumentError.value(
        invoiceDiscount,
        'invoiceDiscount',
        'exceeds amount after line discounts',
      );
    }
    return PurchaseInvoiceTotals(
      subtotal: subtotal,
      lineDiscount: lineDiscount,
      invoiceDiscount: invoiceDiscount,
      tax: tax,
      total: afterLineDiscount - invoiceDiscount + tax,
    );
  }
}
