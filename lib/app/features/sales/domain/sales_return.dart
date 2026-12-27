import 'dart:math';

import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';

typedef ReturnableLine = ({
  int id,
  String product,
  String? sku,
  String? color,
  String? size,
  Decimal sold,
  Decimal returned,
  Decimal remaining,
  Money refundPrice,
  List<String> barcodes,
});

typedef SalesReturnContext = ({
  SalesHistoryRow invoice,
  int? warehouseId,
  int? sessionId,
  Money paid,
  Money cashLimit,
  MoneyRounding rounding,
  bool hasDamagedWarehouse,
  Set<String> blockedReasons,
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
});

final class SalesReturnRequest {
  SalesReturnRequest({
    required this.id,
    required this.saleId,
    required this.warehouseId,
    required this.method,
    required this.sessionId,
    required this.currencyId,
    required Iterable<ReturnSelection> selections,
  }) : selections = List.unmodifiable(selections);

  final String id;
  final int saleId;
  final int warehouseId;
  final RefundMethod method;
  final int? sessionId;
  final int currencyId;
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
  final prices = {for (final line in context.lines) line.id: line.refundPrice};
  final lineRounding = MoneyRounding(decimalPlaces: 4);
  return Money.sum(context.invoice.currency.currencyId, [
    for (final selection in selections)
      prices[selection.saleItemId]!
          .times(selection.quantity)
          .rounded(lineRounding),
  ]).rounded(context.rounding);
}
