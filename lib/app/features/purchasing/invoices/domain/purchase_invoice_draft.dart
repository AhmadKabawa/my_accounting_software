import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class PurchaseInvoiceLineDraft {
  const PurchaseInvoiceLineDraft({
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
    required this.discount,
    required this.tax,
    this.taxRateId,
    this.notes,
  });

  final int variantId;
  final int warehouseId;
  final Decimal quantity;
  final Money unitCost;
  final Money discount;
  final Money tax;
  final int? taxRateId;
  final String? notes;
}

class PurchaseInvoiceDraft {
  const PurchaseInvoiceDraft({
    required this.supplierId,
    required this.branchId,
    required this.currencyId,
    required this.exchangeRate,
    required this.invoiceDate,
    required this.invoiceDiscount,
    required this.lines,
    this.invoiceNumber,
    this.dueDate,
    this.receivingWarehouseId,
    this.notes,
  });

  final int supplierId;
  final int branchId;
  final int currencyId;
  final Decimal exchangeRate;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final String? invoiceNumber;
  final int? receivingWarehouseId;
  final Money invoiceDiscount;
  final String? notes;
  final List<PurchaseInvoiceLineDraft> lines;

  void validate() {
    if (supplierId <= 0 || branchId <= 0 || currencyId <= 0) {
      throw ArgumentError('supplier, branch and currency are required');
    }
    if (exchangeRate <= Decimal.zero) {
      throw ArgumentError.value(exchangeRate, 'exchangeRate', 'must be positive');
    }
    if (dueDate != null && dueDate!.isBefore(invoiceDate)) {
      throw ArgumentError.value(dueDate, 'dueDate', 'must not precede invoiceDate');
    }
    if (lines.isEmpty) throw ArgumentError('at least one invoice line is required');
    if (invoiceDiscount.currencyId != currencyId || invoiceDiscount.isNegative) {
      throw ArgumentError.value(invoiceDiscount, 'invoiceDiscount');
    }
    for (final line in lines) {
      if (line.variantId <= 0 || line.warehouseId <= 0) {
        throw ArgumentError('variant and warehouse are required for each line');
      }
      if (line.quantity <= Decimal.zero || !line.unitCost.isPositive) {
        throw ArgumentError('quantity and unit cost must be positive');
      }
      if (line.unitCost.currencyId != currencyId ||
          line.discount.currencyId != currencyId ||
          line.tax.currencyId != currencyId) {
        throw ArgumentError('all line amounts must use the invoice currency');
      }
      if (line.discount.isNegative || line.tax.isNegative) {
        throw ArgumentError('discount and tax must not be negative');
      }
    }
  }
}
