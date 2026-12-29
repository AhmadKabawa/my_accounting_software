import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

enum RefundMethod {
  cash('CASH_REFUND'),
  credit('CUSTOMER_CREDIT');

  const RefundMethod(this.code);
  final String code;
}

enum ReturnCondition {
  sellable('SELLABLE'),
  damaged('DAMAGED'),
  defective('DEFECTIVE');

  const ReturnCondition(this.code);
  final String code;
}

typedef SalesHistoryRow = ({
  int id,
  int saleId,
  int branchId,
  int? customerId,
  int? sessionId,
  String number,
  String invoiceNumber,
  String? customer,
  String? cashier,
  String branch,
  DateTime date,
  CurrencyDisplay currency,
  Money total,
  String paymentStatus,
  RefundMethod? refundMethod,
  bool hasReturn,
});

typedef SalesHistoryLine = ({
  int id,
  int? productId,
  int? variantId,
  String product,
  String? sku,
  String? color,
  String? size,
  Decimal quantity,
  Decimal? returned,
  Money price,
  Money? discount,
  Money net,
  ReturnCondition? condition,
  String? reason,
  bool? restock,
});

typedef SalesHistoryPayment = ({
  int id,
  String? reference,
  String? method,
  String type,
  DateTime date,
  Money amount,
});

typedef SalesHistoryReturn = ({
  int id,
  String number,
  DateTime date,
  Money amount,
  RefundMethod method,
});

typedef SalesHistoryDocument = ({
  SalesHistoryRow row,
  String? invoiceCode,
  String? notes,
  DateTime? dueDate,
  Decimal exchangeRate,
  Money subtotal,
  Money discount,
  Money tax,
  Money rounding,
  SalesCheckoutReceipt? receipt,
  bool canReturn,
  bool paymentsHidden,
  List<SalesHistoryLine> lines,
  List<SalesHistoryPayment> payments,
  List<SalesHistoryReturn> returns,
});

typedef SalesReceiptAmount = ({Money amount, CurrencyDisplay currency});

typedef SalesCheckoutReceipt = ({
  String? branch,
  String? cashier,
  String? customer,
  Money paid,
  Money remaining,
  List<
    ({
      String? product,
      String? sku,
      String? color,
      String? size,
      Decimal quantity,
      Money price,
      Money net,
    })
  >
  lines,
  List<({String method, SalesReceiptAmount tender, Money settled})> tenders,
  SalesReceiptAmount? change,
});

typedef SalesFilterOption = ({String id, String label});

enum SalesFilter {
  branch('branch_id'),
  customer('customer_id'),
  cashier('cashier_id'),
  session('session_id'),
  payment('payment_status');

  const SalesFilter(this.field);
  final String field;
}
