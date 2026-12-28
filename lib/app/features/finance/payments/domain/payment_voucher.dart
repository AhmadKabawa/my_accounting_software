import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';

enum PaymentVoucherType {
  supplierPayment, customerReceipt, refund, ownerWithdrawal, ownerContribution;

  bool get isOwner => this == ownerWithdrawal || this == ownerContribution;
  bool get genericEditable => !isOwner;
}

enum PaymentVoucherContext {
  regularPayment,
  advancePayment,
  onPurchaseReceipt,
  saleReceipt,
}

enum PaymentVoucherStatus { draft, posted, cancelled, reversed }

enum PaymentLineDirection { incoming, outgoing }

enum PaymentLineType { payment, changeGiven, customerRefund, supplierRefund }

enum PaymentMethod { cash, card, bankTransfer, cheque, eWallet }

class PaymentVoucherLine {
  const PaymentVoucherLine({
    required this.id,
    required this.financialAccountId,
    required this.currencyId,
    required this.amount,
    required this.direction,
    required this.lineType,
    required this.method,
    this.currencyCode,
    this.currencyDecimalPlaces,
    this.accountName,
    this.quote,
    this.side,
    this.exchangeRate,
    this.referenceNumber,
    this.notes,
  });
  final int id;
  final int financialAccountId;
  final int currencyId;
  final Money amount;
  final PaymentLineDirection direction;
  final PaymentLineType lineType;
  final PaymentMethod method;
  final String? currencyCode, accountName, side;
  final int? currencyDecimalPlaces;
  final Decimal? quote;
  final Decimal? exchangeRate;
  final String? referenceNumber;
  final String? notes;

  /// The posting routine stores the accounting multiplier on each line and
  /// books the base amount at four decimal places.
  Money? savedBaseAmount(int baseCurrencyId) {
    if (currencyId == baseCurrencyId) return amount;
    final multiplier = exchangeRate;
    if (multiplier == null || multiplier <= Decimal.zero) return null;
    return amount
        .convert(rate: multiplier, toCurrencyId: baseCurrencyId)
        .rounded(MoneyRounding(decimalPlaces: 4));
  }
}

class PaymentVoucherAllocation {
  const PaymentVoucherAllocation({
    required this.id,
    required this.kind,
    required this.debtCurrencyId,
    required this.sourceCurrencyId,
    required this.settledAmount,
    required this.sourceAmount,
    this.documentId,
    this.documentKind,
    this.paymentLineId,
    this.exchangeRate,
  });
  final int id;
  final PaymentAllocationKind kind;
  final int? documentId;
  final PaymentAllocationDocumentKind? documentKind;
  final int? paymentLineId;
  final int debtCurrencyId;
  final int sourceCurrencyId;
  final Money settledAmount;
  final Money sourceAmount;
  final Decimal? exchangeRate;
}

class PaymentVoucher {
  const PaymentVoucher({
    required this.id,
    required this.type,
    required this.context,
    required this.status,
    required this.branchId,
    required this.paymentDate,
    required this.lines,
    required this.allocations,
    this.reasonId,
    this.partyId,
    this.branchName,
    this.partyName,
    this.referenceNumber,
    this.notes,
    this.reversalOfPaymentId,
  });
  final int id;
  final PaymentVoucherType type;
  final PaymentVoucherContext context;
  final PaymentVoucherStatus status;
  final int branchId;
  final int? reasonId;
  final int? partyId;
  final String? branchName;
  final String? partyName;
  final DateTime paymentDate;
  final String? referenceNumber;
  final String? notes;
  final int? reversalOfPaymentId;
  final List<PaymentVoucherLine> lines;
  final List<PaymentVoucherAllocation> allocations;

  Money? savedBaseTotal(int sourceCurrencyId, int baseCurrencyId) {
    var total = Money.zero(baseCurrencyId);
    for (final line in lines.where(
      (line) => line.currencyId == sourceCurrencyId,
    )) {
      final value = line.savedBaseAmount(baseCurrencyId);
      if (value == null) return null;
      total += line.lineType == PaymentLineType.changeGiven ? -value : value;
    }
    return total;
  }

  /// Net native amount within each currency of this voucher.
  Map<PaymentVoucherLine, Money> get nativeTotals {
    final metadata = <int, PaymentVoucherLine>{};
    final totals = <int, Money>{};
    for (final line in lines) {
      final id = line.currencyId;
      metadata[id] = line;
      final signed = line.lineType == PaymentLineType.changeGiven
          ? -line.amount
          : line.amount;
      totals[id] = (totals[id] ?? Money.zero(id)) + signed;
    }
    return {
      for (final entry in totals.entries) metadata[entry.key]!: entry.value,
    };
  }
}
