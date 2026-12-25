import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';

import 'purchase_invoice_reference_data.dart';

enum PurchaseInvoiceStatus { draft, posted, cancelled }

enum PurchaseInvoicePaymentStatus { unpaid, partial, paid }

class PurchaseInvoiceItem extends Equatable {
  const PurchaseInvoiceItem({
    required this.id,
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
    required this.discount,
    required this.tax,
    required this.totalCost,
    this.taxRateId,
    this.variantLabel,
    this.productId,
    this.productName,
    this.sku,
    this.notes,
  });

  final int id;
  final int variantId;
  final int? productId;
  final String? productName;
  final int warehouseId;
  final Decimal quantity;

  /// Null when the caller may not view costs.
  final Money? unitCost;
  final Money discount;
  final Money tax;
  final Money? totalCost;
  final int? taxRateId;
  final String? variantLabel;
  final String? sku;
  final String? notes;

  @override
  List<Object?> get props => [
    id,
    variantId,
    productId,
    productName,
    warehouseId,
    quantity,
    unitCost,
    discount,
    tax,
    totalCost,
    taxRateId,
    variantLabel,
    sku,
    notes,
  ];
}

class PurchaseInvoice extends Equatable {
  const PurchaseInvoice({
    required this.id,
    required this.supplierId,
    required this.branchId,
    required this.currencyId,
    required this.baseCurrencyId,
    required this.exchangeRate,
    required this.invoiceDate,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.totalBase,
    required this.status,
    required this.paymentStatus,
    required this.items,
    this.invoiceNumber,
    this.dueDate,
    this.supplierName,
    this.notes,
    this.exchangeRateReason,
    this.fxSelection,
    this.postedAt,
    this.currency,
    this.baseCurrency,
  });

  final int id;
  final int supplierId;
  final int branchId;
  final int currencyId;
  final int baseCurrencyId;
  final Decimal exchangeRate;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final String? invoiceNumber;
  final String? supplierName;
  final String? notes;
  final String? exchangeRateReason;
  final FxRateSelection? fxSelection;
  final DateTime? postedAt;
  final PurchaseCurrencyOption? currency;
  final PurchaseCurrencyOption? baseCurrency;
  final PurchaseInvoiceStatus status;
  final PurchaseInvoicePaymentStatus paymentStatus;

  /// Server subtotal after per-line discounts, before invoice-level discount and tax.
  final Money subtotal;
  Money get subtotalAfterLineDiscounts => subtotal;
  final Money discount;
  final Money tax;
  final Money total;
  final Money totalBase;
  final List<PurchaseInvoiceItem> items;

  bool get isDraft => status == PurchaseInvoiceStatus.draft;
  bool get isPosted => status == PurchaseInvoiceStatus.posted;

  @override
  List<Object?> get props => [
    id,
    supplierId,
    branchId,
    currencyId,
    baseCurrencyId,
    exchangeRate,
    invoiceDate,
    dueDate,
    invoiceNumber,
    supplierName,
    notes,
    exchangeRateReason,
    fxSelection,
    postedAt,
    currency,
    baseCurrency,
    status,
    paymentStatus,
    subtotal,
    discount,
    tax,
    total,
    totalBase,
    items,
  ];
}
