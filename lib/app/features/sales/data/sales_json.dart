import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';

typedef SalesJson = Map<String, dynamic>;

List<SalesJson> salesRows(SalesJson json, String key) =>
    (json[key] as List<dynamic>).cast<SalesJson>();

int? _optionalId(Object? value) => value is int && value > 0 ? value : null;

Decimal _decimal(Object? value) => Decimal.parse(value.toString());

RefundMethod? _method(Object? code) =>
    RefundMethod.values.where((value) => value.code == code).firstOrNull;

ReturnCondition? _condition(Object? code) =>
    ReturnCondition.values.where((value) => value.code == code).firstOrNull;

SalesHistoryRow salesRow(SalesJson json) {
  final currencyId = json['currency_id'] as int;
  return (
    id: json['id'] as int,
    saleId: json['sale_id'] as int,
    branchId: json['branch_id'] as int,
    customerId: json['customer_id'] as int?,
    sessionId: json['session_id'] as int?,
    number: json['number'] as String,
    invoiceNumber: json['invoice_number'] as String,
    customer: json['customer'] as String?,
    cashier: json['cashier'] as String?,
    branch: json['branch'] as String,
    date: DateTime.parse(json['at'] as String),
    currency: CurrencyDisplay(
      currencyId: currencyId,
      decimalPlaces: json['decimals'] as int,
      label: json['currency'] as String,
    ),
    total: Money.fromRaw(json['amount'], currencyId),
    paymentStatus: json['payment_status'] as String,
    refundMethod: _method(json['refund_method']),
    hasReturn: json['has_return'] as bool,
  );
}

SalesHistoryDocument salesDocument(SalesJson json) {
  final row = salesRow(json);
  final currency = row.currency.currencyId;
  Money amount(Object? value) => Money.fromRaw(value, currency);
  return (
    row: row,
    invoiceCode: json['invoice_code'] as String?,
    notes: json['notes'] as String?,
    dueDate: DateTime.tryParse(json['due_date'] as String? ?? ''),
    exchangeRate: _decimal(json['exchange_rate']),
    subtotal: amount(json['subtotal']),
    discount: amount(json['discount']),
    tax: amount(json['tax']),
    rounding: amount(json['rounding']),
    receipt: json['receipt'] == null
        ? null
        : _checkoutReceipt(json['receipt'] as SalesJson, currency),
    canReturn: json['can_return'] as bool,
    paymentsHidden: json['payments_hidden'] as bool,
    lines: [
      for (final item in salesRows(json, 'items'))
        (
          id: item['id'] as int,
          productId: _optionalId(item['product_id']),
          variantId: _optionalId(item['variant_id']),
          product: item['product'] as String,
          sku: item['sku'] as String?,
          size: item['size'] as String?,
          color: item['color'] as String?,
          quantity: _decimal(item['quantity']),
          returned: item['returned'] == null
              ? null
              : _decimal(item['returned']),
          price: amount(item['price']),
          net: amount(item['net']),
          discount: item['discount'] == null ? null : amount(item['discount']),
          condition: _condition(item['condition']),
          reason: item['reason'] as String?,
          restock: item['restock'] as bool?,
        ),
    ],
    payments: [
      for (final item in salesRows(json, 'payments'))
        (
          id: item['payment_id'] as int,
          reference: item['reference'] as String?,
          method: item['method'] as String?,
          type: item['type'] as String,
          date: DateTime.parse(item['date'] as String),
          amount: amount(item['amount']),
        ),
    ],
    returns: [
      for (final item in salesRows(json, 'returns'))
        (
          id: item['id'] as int,
          number: item['number'] as String,
          date: DateTime.parse(item['at'] as String),
          amount: amount(item['amount']),
          method: _method(item['refund_method'])!,
        ),
    ],
  );
}

SalesCheckoutReceipt _checkoutReceipt(SalesJson json, int currencyId) {
  Money money(Object? value) => Money.fromRaw(value, currencyId);
  SalesReceiptAmount native(SalesJson row) {
    final id = row['currency_id'] as int;
    return (
      amount: Money.fromRaw(row['amount'], id),
      currency: CurrencyDisplay(
        currencyId: id,
        decimalPlaces: row['decimals'] as int,
        label: row['currency'] as String,
      ),
    );
  }

  return (
    branch: json['branch'] as String?,
    cashier: json['cashier'] as String?,
    customer: json['customer'] as String?,
    paid: money(json['paid']),
    remaining: money(json['remaining']),
    lines: [
      for (final item in salesRows(json, 'items'))
        (
          product: item['product'] as String?,
          sku: item['sku'] as String?,
          color: item['color'] as String?,
          size: item['size'] as String?,
          quantity: _decimal(item['quantity']),
          price: money(item['price']),
          net: money(item['net']),
        ),
    ],
    tenders: [
      for (final row in salesRows(json, 'tenders'))
        (
          method: row['method'] as String,
          tender: native(row),
          settled: money(row['settled']),
        ),
    ],
    change: json['change'] == null ? null : native(json['change'] as SalesJson),
  );
}

SalesReturnContext salesReturnContext(SalesJson json) {
  final invoice = salesRow(json);
  final currency = invoice.currency.currencyId;
  return (
    invoice: invoice,
    warehouseId: json['warehouse_id'] as int?,
    sessionId: json['refund_session_id'] as int?,
    paid: Money.fromRaw(json['paid'], currency),
    cashLimit: Money.fromRaw(json['cash_limit'], currency),
    previousRefund: Money.fromRaw(json['previous_refund'], currency),
    rounding: MoneyRounding.fromCurrencyRow(
      decimalPlaces: invoice.currency.decimalPlaces,
      roundingIncrement: json['rounding_increment'],
      roundingMethod: json['rounding_method'] as String,
    ),
    hasDamagedWarehouse: json['has_damaged_warehouse'] as bool,
    customerAssignment: switch (json['customer_assignment']) {
      {
        'version': 1,
        'allowed': final bool allowed,
        'can_search': final bool canSearch,
        'can_quick_add': final bool canQuickAdd,
      } =>
        (allowed: allowed, canSearch: canSearch, canQuickAdd: canQuickAdd),
      _ => null,
    },
    blockedReasons: (json['blocked_reasons'] as List<dynamic>)
        .cast<String>()
        .toSet(),
    lines: [
      for (final item in salesRows(json, 'items'))
        (
          id: item['id'] as int,
          productId: _optionalId(item['product_id']),
          variantId: _optionalId(item['variant_id']),
          product: item['product'] as String,
          sku: item['sku'] as String?,
          size: item['size'] as String?,
          color: item['color'] as String?,
          sold: _decimal(item['sold']),
          returned: _decimal(item['returned']),
          remaining: _decimal(item['remaining']),
          refundPrice: Money.fromRaw(item['refund_price'], currency),
          refundValue: Money.fromRaw(item['refund_value'], currency),
          barcodes: (item['barcodes'] as List<dynamic>).cast<String>(),
        ),
    ],
  );
}

SalesJson salesReturnPayload(SalesReturnRequest request) => {
  'request_id': request.id,
  'sale_id': request.saleId,
  'warehouse_id': request.warehouseId,
  'refund_method': request.method.code,
  if (request.sessionId != null) 'session_id': request.sessionId,
  if (request.method == RefundMethod.credit && request.customerId != null)
    'customer_id': request.customerId,
  'items': [
    for (final item in request.selections)
      {
        'sale_item_id': item.saleItemId,
        'quantity': item.quantity.toString(),
        'condition': item.condition.code,
        'reason': item.reason.trim(),
        'restock': item.restock,
      },
  ],
};
