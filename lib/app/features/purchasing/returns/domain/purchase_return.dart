import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:decimal/decimal.dart';

enum ReturnStatus {
  draft,
  posted,
  cancelled;

  String get code => name.toUpperCase();
  static ReturnStatus decode(String code) => values.byName(code.toLowerCase());
}

enum ReturnSettlement {
  supplierCredit('SUPPLIER_CREDIT'),
  cashRefund('CASH_REFUND');

  const ReturnSettlement(this.code);
  final String code;
  static ReturnSettlement decode(String code) =>
      values.firstWhere((v) => v.code == code);
}

class PurchaseReturn {
  const PurchaseReturn({
    required this.id,
    required this.number,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.supplierId,
    required this.supplier,
    required this.branch,
    required this.warehouse,
    required this.currencyId,
    required this.currencyCode,
    required this.date,
    required this.version,
    required this.status,
    required this.settlement,
    this.amount,
    this.reason,
    this.notes,
    this.refundId,
    this.refundNumber,
  });
  final int id, invoiceId, supplierId, branch, warehouse, currencyId;
  final String number, version;
  final String? invoiceNumber,
      supplier,
      currencyCode,
      reason,
      notes,
      refundNumber;
  final DateTime date;
  final ReturnStatus status;
  final ReturnSettlement settlement;
  final Money? amount;
  final int? refundId;
}

class ReturnInvoiceOption {
  const ReturnInvoiceOption(this.id, this.number, this.supplier, this.branch);
  final int id, branch;
  final String number;
  final String? supplier;
}

class ReturnInvoice {
  const ReturnInvoice({
    required this.option,
    required this.supplierId,
    required this.currencyId,
    required this.currencyCode,
    required this.date,
    required this.discount,
    required this.lines,
  });
  final ReturnInvoiceOption option;
  final int supplierId, currencyId;
  final String currencyCode;
  final DateTime date;
  final Decimal discount;
  final List<ReturnInvoiceLine> lines;
  bool get hasDiscount =>
      discount != Decimal.zero ||
      lines.any((line) => line.discount != Decimal.zero);
}

class ReturnInvoiceLine {
  const ReturnInvoiceLine({
    required this.id,
    required this.variantId,
    required this.productId,
    required this.product,
    required this.variant,
    required this.quantity,
    required this.returned,
    required this.cost,
    required this.tax,
    required this.discount,
  });
  final int id, variantId, productId;
  final String? product, variant;
  final Decimal quantity, returned, cost, tax, discount;
  Decimal get available =>
      returned < quantity ? quantity - returned : Decimal.zero;
}

typedef ReturnQuote = ({Money net, Money tax, Money total});

class ReturnPreview {
  const ReturnPreview(this.pieces, this.value, this.tax, [this.quotedTotal]);
  final Money? quotedTotal;
  final Decimal pieces;
  final Money value, tax;
  Money get total => quotedTotal ?? value + tax;

  factory ReturnPreview.calculate(
    ReturnInvoice invoice,
    Map<int, Decimal> quantities, {
    Iterable<ReturnInvoiceLine>? scopedLines,
  }) {
    var pieces = Decimal.zero;
    var value = Decimal.zero;
    var tax = Decimal.zero;
    for (final line in scopedLines ?? invoice.lines) {
      final quantity = quantities[line.id];
      if (quantity == null || quantity <= Decimal.zero) continue;
      pieces += quantity;
      value += (quantity * line.cost).round(scale: 4);
      if (line.quantity > Decimal.zero) {
        // PostgreSQL round(numeric, 4), keeping the division exact to the tie.
        final share = line.tax * quantity / line.quantity;
        final scaled = share.numerator.abs() * BigInt.from(10000);
        final rounded =
            (scaled * BigInt.two + share.denominator) ~/
            (share.denominator * BigInt.two);
        tax +=
            Decimal.parse(rounded.toString()) *
            Decimal.parse(share.numerator.isNegative ? '-0.0001' : '0.0001');
      }
    }
    return ReturnPreview(
      pieces,
      Money(value, invoice.currencyId),
      Money(tax, invoice.currencyId),
    );
  }
}

class ReturnLine {
  const ReturnLine(
    this.invoiceItem,
    this.variantId,
    this.label,
    this.quantity,
    this.cost, {
    this.productId,
    this.product,
    this.lineValue,
  });
  final int invoiceItem, variantId;
  final int? productId;
  final String? label, product;
  final Decimal quantity;
  final Money? cost, lineValue;
}

class ReturnRefund {
  const ReturnRefund(this.id, this.number, {required this.posted});
  final int id;
  final String? number;
  final bool posted;
}
