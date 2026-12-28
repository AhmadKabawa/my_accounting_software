import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';

class PaymentVoucherLineDraft {
  const PaymentVoucherLineDraft({
    required this.financialAccountId,
    required this.currencyId,
    required this.amount,
    required this.direction,
    required this.lineType,
    required this.method,
    this.exchangeRate,
    this.referenceNumber,
    this.notes,
  });
  final int financialAccountId;
  final int currencyId;
  final Money amount;
  final PaymentLineDirection direction;
  final PaymentLineType lineType;
  final PaymentMethod method;
  final Decimal? exchangeRate;
  final String? referenceNumber;
  final String? notes;
}

class PaymentVoucherAllocationDraft {
  const PaymentVoucherAllocationDraft({
    required this.kind,
    required this.debtCurrencyId,
    required this.sourceCurrencyId,
    required this.settledAmount,
    required this.sourceAmount,
    this.documentId,
    this.documentKind,
    this.paymentLineIndex = 0,
    this.exchangeRate,
  });
  final PaymentAllocationKind kind;
  final int? documentId;
  final PaymentAllocationDocumentKind? documentKind;
  final int paymentLineIndex;
  final int debtCurrencyId;
  final int sourceCurrencyId;
  final Money settledAmount;
  final Money sourceAmount;
  final Decimal? exchangeRate;
}

class PaymentVoucherDraft {
  const PaymentVoucherDraft({
    required this.type,
    required this.context,
    required this.branchId,
    required this.paymentDate,
    required this.lines,
    required this.allocations,
    this.reasonId,
    this.partyId,
    this.referenceNumber,
    this.notes,
  });
  final PaymentVoucherType type;
  final PaymentVoucherContext context;
  final int branchId;
  final int? reasonId;
  final int? partyId;
  final DateTime paymentDate;
  final String? referenceNumber;
  final String? notes;
  final List<PaymentVoucherLineDraft> lines;
  final List<PaymentVoucherAllocationDraft> allocations;
  void validate() {
    // Owner movements use their own one-line, non-allocation contract.
    if (!type.genericEditable) throw ArgumentError('Owner payment requires the owner transaction editor');
    if (reasonId != null && reasonId! <= 0) throw ArgumentError('reasonId');
    if (branchId <= 0) throw ArgumentError.value(branchId, 'branchId');
    if (partyId == null || partyId! <= 0)
      throw ArgumentError('a valid party is required');
    if (lines.isEmpty)
      throw ArgumentError('at least one payment line is required');
    if (context == PaymentVoucherContext.onPurchaseReceipt &&
        type != PaymentVoucherType.supplierPayment)
      throw ArgumentError(
        'on-purchase-receipt context requires a supplier payment',
      );
    if (context == PaymentVoucherContext.saleReceipt &&
        type != PaymentVoucherType.customerReceipt)
      throw ArgumentError('sale-receipt context requires a customer receipt');
    for (final line in lines) {
      if (line.financialAccountId <= 0 ||
          line.currencyId <= 0 ||
          line.amount.currencyId != line.currencyId ||
          !line.amount.isPositive)
        throw ArgumentError(
          'payment line account, currency and positive amount are required',
        );
      if (line.exchangeRate != null && line.exchangeRate! <= Decimal.zero)
        throw ArgumentError('payment line exchange rate must be positive');
      switch (type) {
        case PaymentVoucherType.supplierPayment:
          if (line.direction != PaymentLineDirection.outgoing ||
              line.lineType != PaymentLineType.payment)
            throw ArgumentError(
              'supplier payment lines must be outgoing payment lines',
            );
          break;
        case PaymentVoucherType.customerReceipt:
          if (line.direction != PaymentLineDirection.incoming ||
              line.lineType != PaymentLineType.payment)
            throw ArgumentError(
              'customer receipt lines must be incoming payment lines',
            );
          break;
        case PaymentVoucherType.ownerWithdrawal:
        case PaymentVoucherType.ownerContribution:
          throw ArgumentError('Owner payment requires the owner transaction editor');
        case PaymentVoucherType.refund:
          final c =
              line.direction == PaymentLineDirection.outgoing &&
              line.lineType == PaymentLineType.customerRefund;
          final s =
              line.direction == PaymentLineDirection.incoming &&
              line.lineType == PaymentLineType.supplierRefund;
          if (!c && !s)
            throw ArgumentError(
              'refund line direction and line type do not match',
            );
          break;
      }
    }
    final sums = <int, Money>{};
    for (final a in allocations) {
      if (a.kind == PaymentAllocationKind.advanceApplication)
        throw ArgumentError('advance applications must use apply_advance');
      if (a.paymentLineIndex < 0 || a.paymentLineIndex >= lines.length)
        throw ArgumentError('allocation references an unknown payment line');
      if (!a.settledAmount.isPositive || !a.sourceAmount.isPositive)
        throw ArgumentError('allocation amounts must be positive');
      if (a.settledAmount.currencyId != a.debtCurrencyId ||
          a.sourceAmount.currencyId != a.sourceCurrencyId)
        throw ArgumentError('allocation currencies do not match their amounts');
      final line = lines[a.paymentLineIndex];
      if (line.currencyId != a.sourceCurrencyId)
        throw ArgumentError(
          'allocation source currency must match its payment line',
        );
      if (a.debtCurrencyId != a.sourceCurrencyId &&
          (a.exchangeRate == null || a.exchangeRate! <= Decimal.zero))
        throw ArgumentError(
          'cross-currency allocation requires a positive exchange rate',
        );
      if (a.kind == PaymentAllocationKind.debt) {
        final expected = switch (type) {
          PaymentVoucherType.supplierPayment =>
            PaymentAllocationDocumentKind.purchaseInvoice,
          PaymentVoucherType.customerReceipt =>
            PaymentAllocationDocumentKind.sale,
          PaymentVoucherType.refund || PaymentVoucherType.ownerWithdrawal || PaymentVoucherType.ownerContribution => null,
        };
        if (expected == null ||
            a.documentKind != expected ||
            a.documentId == null ||
            a.documentId! <= 0)
          throw ArgumentError(
            'debt allocation document does not match voucher type',
          );
      }
      if (a.kind == PaymentAllocationKind.refund) {
        final expected = line.lineType == PaymentLineType.customerRefund
            ? PaymentAllocationDocumentKind.salesReturn
            : PaymentAllocationDocumentKind.purchaseReturn;
        if (type != PaymentVoucherType.refund ||
            a.documentKind != expected ||
            a.documentId == null ||
            a.documentId! <= 0)
          throw ArgumentError(
            'refund allocation document does not match refund line',
          );
      }
      if (a.kind == PaymentAllocationKind.advance &&
          (type == PaymentVoucherType.refund ||
              a.documentId != null ||
              a.documentKind != null ||
              a.debtCurrencyId != a.sourceCurrencyId))
        throw ArgumentError(
          'advance allocation must be same-currency and have no document',
        );
      if (context == PaymentVoucherContext.advancePayment &&
          a.kind != PaymentAllocationKind.advance)
        throw ArgumentError(
          'advance payment context only accepts advance allocations',
        );
      if (context == PaymentVoucherContext.onPurchaseReceipt &&
          (a.kind != PaymentAllocationKind.debt ||
              a.documentKind != PaymentAllocationDocumentKind.purchaseInvoice))
        throw ArgumentError(
          'on-purchase-receipt context must settle a purchase invoice',
        );
      if (context == PaymentVoucherContext.saleReceipt &&
          (a.kind != PaymentAllocationKind.debt ||
              a.documentKind != PaymentAllocationDocumentKind.sale))
        throw ArgumentError('sale-receipt context must settle a sale');
      sums[a.paymentLineIndex] =
          (sums[a.paymentLineIndex] ?? Money.zero(line.currencyId)) +
          a.sourceAmount;
    }
    for (var i = 0; i < lines.length; i++) {
      if ((sums[i] ?? Money.zero(lines[i].currencyId)) != lines[i].amount)
        throw ArgumentError(
          'each payment line must be fully allocated to debt, refund or advance',
        );
    }
  }
}
