import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

enum PurchaseInvoiceStatus { draft, posted, cancelled }
enum PurchaseInvoicePaymentStatus { unpaid, partial, paid }

class PurchaseInvoiceItem {
  const PurchaseInvoiceItem({
    required this.id,
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
    required this.discount,
    required this.tax,
    required this.totalCost,
    this.variantLabel,
    this.sku,
    this.notes,
  });

  final int id;
  final int variantId;
  final int warehouseId;
  final Decimal quantity;
  final Money unitCost;
  final Money discount;
  final Money tax;
  final Money totalCost;
  final String? variantLabel;
  final String? sku;
  final String? notes;
}

class PurchaseInvoice {
  const PurchaseInvoice({
    required this.id,
    required this.supplierId,
    required this.branchId,
    required this.currencyId,
    required this.exchangeRate,
    required this.invoiceDate,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.status,
    required this.paymentStatus,
    required this.items,
    this.invoiceNumber,
    this.dueDate,
    this.supplierName,
    this.notes,
    this.postedAt,
  });

  final int id;
  final int supplierId;
  final int branchId;
  final int currencyId;
  final Decimal exchangeRate;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final String? invoiceNumber;
  final String? supplierName;
  final String? notes;
  final DateTime? postedAt;
  final PurchaseInvoiceStatus status;
  final PurchaseInvoicePaymentStatus paymentStatus;
  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money total;
  final List<PurchaseInvoiceItem> items;

  bool get isDraft => status == PurchaseInvoiceStatus.draft;
  bool get isPosted => status == PurchaseInvoiceStatus.posted;
}
