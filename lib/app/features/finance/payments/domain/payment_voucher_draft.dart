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
    required this.method,
    this.exchangeRate,
    this.referenceNumber,
    this.notes,
  });

  final int financialAccountId;
  final int currencyId;
  final Money amount;
  final PaymentLineDirection direction;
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
    this.exchangeRate,
  });

  final PaymentAllocationKind kind;
  final int? documentId;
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
    this.partyId,
    this.referenceNumber,
    this.notes,
  });

  final PaymentVoucherType type;
  final PaymentVoucherContext context;
  final int branchId;
  final int? partyId;
  final DateTime paymentDate;
  final String? referenceNumber;
  final String? notes;
  final List<PaymentVoucherLineDraft> lines;
  final List<PaymentVoucherAllocationDraft> allocations;

  void validate() {
    if (branchId <= 0) throw ArgumentError.value(branchId, 'branchId');
    if (type != PaymentVoucherType.refund && (partyId == null || partyId! <= 0)) {
      throw ArgumentError('a valid party is required');
    }
    if (lines.isEmpty) throw ArgumentError('at least one payment line is required');
    for (final line in lines) {
      if (line.financialAccountId <= 0 || line.currencyId <= 0 ||
          line.amount.currencyId != line.currencyId || !line.amount.isPositive) {
        throw ArgumentError('payment line account, currency and positive amount are required');
      }
      if (line.exchangeRate != null && line.exchangeRate! <= Decimal.zero) {
        throw ArgumentError('payment line exchange rate must be positive');
      }
    }
    for (final allocation in allocations) {
      if (!allocation.settledAmount.isPositive || !allocation.sourceAmount.isPositive) {
        throw ArgumentError('allocation amounts must be positive');
      }
      if (allocation.settledAmount.currencyId != allocation.debtCurrencyId ||
          allocation.sourceAmount.currencyId != allocation.sourceCurrencyId) {
        throw ArgumentError('allocation currencies do not match their amounts');
      }
      if (allocation.debtCurrencyId != allocation.sourceCurrencyId &&
          (allocation.exchangeRate == null || allocation.exchangeRate! <= Decimal.zero)) {
        throw ArgumentError('cross-currency allocation requires a positive exchange rate');
      }
      if (allocation.kind == PaymentAllocationKind.debt &&
          (allocation.documentId == null || allocation.documentId! <= 0)) {
        throw ArgumentError('debt allocation requires a document');
      }
      if (allocation.kind == PaymentAllocationKind.advance && allocation.documentId != null) {
        throw ArgumentError('advance allocation cannot reference a debt document');
      }
    }
  }
}
