import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_amounts.dart';

class PurchaseInvoiceLineDraft extends Equatable {
  const PurchaseInvoiceLineDraft({
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
    required this.discount,
    required this.tax,
    this.id,
    this.taxRateId,
    this.notes,
  });

  /// Existing line identity for editing; null for a new or copied line.
  final int? id;
  final int variantId;
  final int warehouseId;
  final Decimal quantity;
  final Money unitCost;
  final Money discount;
  final Money tax;
  final int? taxRateId;
  final String? notes;

  @override
  List<Object?> get props => [
    id,
    variantId,
    warehouseId,
    quantity,
    unitCost,
    discount,
    tax,
    taxRateId,
    notes,
  ];
}

class PurchaseInvoiceDraft extends Equatable {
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
    this.exchangeRateReason = '',
    this.fxSelection,
    this.fxRateId,
  });

  final int supplierId;
  final int branchId;
  final int currencyId;
  final Decimal exchangeRate;
  final DateTime invoiceDate;
  final DateTime? dueDate;

  /// External supplier invoice number, not a generated system number.
  final String? invoiceNumber;
  final int? receivingWarehouseId;
  final Money invoiceDiscount;
  final String? notes;
  final String exchangeRateReason;
  final FxRateSelection? fxSelection;
  final int? fxRateId;
  final List<PurchaseInvoiceLineDraft> lines;

  void validate() {
    if (supplierId <= 0 || branchId <= 0 || currencyId <= 0) {
      throw ArgumentError('Supplier, branch and currency are required');
    }
    if (exchangeRate <= Decimal.zero) {
      throw ArgumentError('Exchange rate must be positive');
    }
    if (dueDate != null && dueDate!.isBefore(invoiceDate)) {
      throw ArgumentError('Due date must not precede invoice date');
    }
    if (lines.isEmpty) {
      throw ArgumentError('At least one invoice line is required');
    }
    final lineIds = <int>{};
    for (final line in lines) {
      if (line.id case final int id) {
        if (id <= 0 || !lineIds.add(id)) {
          throw ArgumentError('Invalid or duplicate existing line identity');
        }
      }
      if (line.variantId <= 0 || line.warehouseId <= 0) {
        throw ArgumentError('Variant and warehouse are required');
      }
    }
    calculateTotals();
  }

  PurchaseInvoiceTotals calculateTotals() =>
      PurchaseInvoiceAmounts.calculateInvoice(
        currencyId: currencyId,
        lines: [
          for (final line in lines)
            PurchaseInvoiceLineInput(
              quantity: line.quantity,
              unitCost: line.unitCost,
              discount: line.discount,
              tax: line.tax,
            ),
        ],
        invoiceDiscount: invoiceDiscount,
      );

  @override
  List<Object?> get props => [
    supplierId,
    branchId,
    currencyId,
    exchangeRate,
    invoiceDate,
    dueDate,
    invoiceNumber,
    receivingWarehouseId,
    invoiceDiscount,
    notes,
    exchangeRateReason,
    fxSelection,
    fxRateId,
    lines,
  ];
}
