import 'dart:math';

import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_decimal_math.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';

typedef ReturnableLine = ({
  int id,
  int? productId,
  int? variantId,
  String product,
  String? sku,
  String? color,
  String? size,
  Decimal sold,
  Decimal returned,
  Decimal remaining,
  Money refundPrice,
  Money refundValue,
  List<String> barcodes,
});

typedef ReturnCustomer = ({int id, String label, String? phone});

typedef ReturnCustomerAssignment = ({
  bool allowed,
  bool canSearch,
  bool canQuickAdd,
});

typedef SalesReturnContext = ({
  SalesHistoryRow invoice,
  int? warehouseId,
  int? sessionId,
  Money paid,
  Money cashLimit,
  Money previousRefund,
  MoneyRounding rounding,
  bool hasDamagedWarehouse,
  Set<String> blockedReasons,
  ReturnCustomerAssignment? customerAssignment,
  List<ReturnableLine> lines,
});

typedef ReturnSelection = ({
  int saleItemId,
  Decimal quantity,
  ReturnCondition condition,
  String reason,
  bool restock,
});

typedef PostedSalesReturn = ({
  int id,
  String number,
  Money amount,
  int? paymentId,
  String? customer,
});

final class SalesReturnRequest {
  SalesReturnRequest({
    required this.id,
    required this.saleId,
    required this.warehouseId,
    required this.method,
    required this.sessionId,
    required this.currencyId,
    this.customerId,
    required Iterable<ReturnSelection> selections,
  }) : selections = List.unmodifiable(selections);

  final String id;
  final int saleId;
  final int warehouseId;
  final RefundMethod method;
  final int? sessionId;
  final int currencyId;
  final int? customerId;
  final List<ReturnSelection> selections;

  static String newId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

Money returnEstimate(
  SalesReturnContext context,
  Iterable<ReturnSelection> selections,
) {
  final quantities = {
    for (final item in selections) item.saleItemId: item.quantity,
  };
  if (quantities.isEmpty)
    return Money.zero(context.invoice.currency.currencyId);

  final invoiceTotal = context.invoice.total;
  final after = [
    for (final line in context.lines)
      (
        line: line,
        quantity: line.returned + (quantities[line.id] ?? Decimal.zero),
      ),
  ];
  final precision = MoneyRounding(decimalPlaces: 4);
  final Money target;
  if (after.every((item) => item.quantity == item.line.sold)) {
    target = invoiceTotal;
  } else {
    final raw = Money.sum(invoiceTotal.currencyId, [
      for (final item in after)
        Money(
          (item.line.refundValue.amount * item.quantity / item.line.sold)
              .toDecimal(scaleOnInfinitePrecision: 32),
          invoiceTotal.currencyId,
        ).rounded(precision),
    ]);
    final currency = context.rounding;
    final rounded = currency.roundingIncrement > Decimal.zero
        ? Money(
            MoneyDecimalMath.roundToIncrement(
              raw.amount,
              currency.roundingIncrement,
              currency.method,
            ),
            raw.currencyId,
          ).rounded(precision)
        : raw.rounded(MoneyRounding(decimalPlaces: currency.decimalPlaces));
    target = rounded > invoiceTotal ? invoiceTotal : rounded;
  }

  final difference = target - context.previousRefund;
  return difference.isNegative
      ? Money.zero(invoiceTotal.currencyId)
      : difference;
}
