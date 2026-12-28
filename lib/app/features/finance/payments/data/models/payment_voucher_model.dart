import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';

class PaymentVoucherModel {
  const PaymentVoucherModel(this.voucher);
  final PaymentVoucher voucher;
  factory PaymentVoucherModel.fromJson(Map<String, dynamic> j) {
    final id = _int(j['id']), branch = _int(j['branch_id']);
    if (id == null || branch == null)
      throw const FormatException('Invalid payment voucher identity');
    final party = _map(j['party']);
    final rawLines = j['payment_lines'], rawAlloc = j['payment_allocations'];
    final lines = rawLines is List
        ? rawLines
              .whereType<Map<String, dynamic>>()
              .map(_line)
              .toList(growable: false)
        : const <PaymentVoucherLine>[];
    final allocations = rawAlloc is List
        ? rawAlloc
              .whereType<Map<String, dynamic>>()
              .map(_allocation)
              .toList(growable: false)
        : const <PaymentVoucherAllocation>[];
    return PaymentVoucherModel(
      PaymentVoucher(
        id: id,
        type: _type('${j['payment_type']}'),
        context: _context('${j['payment_context'] ?? 'REGULAR_PAYMENT'}'),
        status: _status('${j['status'] ?? 'DRAFT'}'),
        branchId: branch,
        reasonId: _int(j['reason_id']),
        branchName: _map(j['branch'])?['name'] as String?,
        partyId: _int(j['party_id']),
        partyName: party?['name'] as String?,
        paymentDate: DateTime.parse('${j['payment_date']}'),
        referenceNumber: j['reference_number'] as String?,
        notes: j['notes'] as String?,
        reversalOfPaymentId: _int(j['reversal_of_payment_id']),
        lines: lines,
        allocations: allocations,
      ),
    );
  }
  static PaymentVoucherLine _line(Map<String, dynamic> j) {
    final id = _int(j['id']),
        account = _int(j['financial_account_id']),
        currency = _int(j['currency_id']);
    if (id == null || account == null || currency == null)
      throw const FormatException('Invalid payment line identity');
    return PaymentVoucherLine(
      id: id,
      financialAccountId: account,
      currencyCode: _map(j['currency'])?['code'] as String?,
      currencyDecimalPlaces: _int(_map(j['currency'])?['decimal_places']),
      accountName: _map(j['account'])?['name'] as String?,
      quote: Decimal.tryParse('${j['fx_quote']}'),
      side: j['fx_side'] as String?,
      currencyId: currency,
      amount: Money.fromRaw(j['amount'], currency),
      direction: switch ('${j['direction']}') {
        'IN' => PaymentLineDirection.incoming,
        'OUT' => PaymentLineDirection.outgoing,
        _ => throw FormatException(
          'Unknown payment direction: ${j['direction']}',
        ),
      },
      lineType: _lineType('${j['line_type'] ?? 'PAYMENT'}'),
      method: _method('${j['payment_method'] ?? 'CASH'}'),
      exchangeRate: j['exchange_rate'] == null
          ? null
          : Decimal.parse('${j['exchange_rate']}'),
      referenceNumber: j['reference_number'] as String?,
      notes: j['notes'] as String?,
    );
  }

  static PaymentVoucherAllocation _allocation(Map<String, dynamic> j) {
    final id = _int(j['id']),
        debt = _int(j['debt_currency_id']),
        source = _int(j['source_currency_id']);
    if (id == null || debt == null || source == null)
      throw const FormatException('Invalid payment allocation identity');
    final kind = switch ('${j['allocation_type']}') {
      'ADVANCE' => PaymentAllocationKind.advance,
      'ADVANCE_APPLICATION' => PaymentAllocationKind.advanceApplication,
      'REFUND' => PaymentAllocationKind.refund,
      'DEBT' => PaymentAllocationKind.debt,
      _ => throw FormatException(
        'Unknown allocation type: ${j['allocation_type']}',
      ),
    };
    final pi = _int(j['purchase_invoice_id']),
        sale = _int(j['sale_id']),
        pr = _int(j['purchase_return_id']),
        sr = _int(j['sales_return_id']);
    final docKind = pi != null
        ? PaymentAllocationDocumentKind.purchaseInvoice
        : sale != null
        ? PaymentAllocationDocumentKind.sale
        : pr != null
        ? PaymentAllocationDocumentKind.purchaseReturn
        : sr != null
        ? PaymentAllocationDocumentKind.salesReturn
        : null;
    return PaymentVoucherAllocation(
      id: id,
      kind: kind,
      documentId: pi ?? sale ?? pr ?? sr,
      documentKind: docKind,
      paymentLineId: _int(j['payment_line_id']),
      debtCurrencyId: debt,
      sourceCurrencyId: source,
      settledAmount: Money.fromRaw(j['settled_amount'], debt),
      sourceAmount: Money.fromRaw(j['source_amount'], source),
      exchangeRate: j['exchange_rate'] == null
          ? null
          : Decimal.parse('${j['exchange_rate']}'),
    );
  }

  static PaymentVoucherType _type(String v) => switch (v) {
    'SUPPLIER_PAYMENT' => PaymentVoucherType.supplierPayment,
    'CUSTOMER_RECEIPT' => PaymentVoucherType.customerReceipt,
    'REFUND' => PaymentVoucherType.refund,
    'OWNER_WITHDRAWAL' => PaymentVoucherType.ownerWithdrawal,
    'OWNER_CONTRIBUTION' => PaymentVoucherType.ownerContribution,
    _ => throw FormatException('Unsupported payment type: $v'),
  };
  static PaymentVoucherContext _context(String v) => switch (v) {
    'REGULAR_PAYMENT' => PaymentVoucherContext.regularPayment,
    'ADVANCE_PAYMENT' => PaymentVoucherContext.advancePayment,
    'ON_PURCHASE_RECEIPT' => PaymentVoucherContext.onPurchaseReceipt,
    'SALE_RECEIPT' => PaymentVoucherContext.saleReceipt,
    _ => throw FormatException('Unknown payment context: $v'),
  };
  static PaymentVoucherStatus _status(String v) => switch (v) {
    'DRAFT' => PaymentVoucherStatus.draft,
    'POSTED' => PaymentVoucherStatus.posted,
    'CANCELLED' => PaymentVoucherStatus.cancelled,
    'REVERSED' => PaymentVoucherStatus.reversed,
    _ => throw FormatException('Unknown payment status: $v'),
  };
  static PaymentLineType _lineType(String v) => switch (v) {
    'PAYMENT' => PaymentLineType.payment,
    'CHANGE_GIVEN' => PaymentLineType.changeGiven,
    'CUSTOMER_REFUND' => PaymentLineType.customerRefund,
    'SUPPLIER_REFUND' => PaymentLineType.supplierRefund,
    _ => throw FormatException('Unknown payment line type: $v'),
  };
  static PaymentMethod _method(String v) => switch (v) {
    'CASH' => PaymentMethod.cash,
    'CARD' => PaymentMethod.card,
    'BANK_TRANSFER' => PaymentMethod.bankTransfer,
    'CHEQUE' => PaymentMethod.cheque,
    'E_WALLET' => PaymentMethod.eWallet,
    _ => throw FormatException('Unknown payment method: $v'),
  };
  static int? _int(Object? v) => v == null
      ? null
      : v is int
      ? v
      : int.tryParse('$v');
  static Map<String, dynamic>? _map(Object? v) =>
      v is Map<String, dynamic> ? v : null;
}
