import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';

enum PaymentAllocationKind { debt, advance, refund, advanceApplication }

enum PaymentAllocationDocumentKind {
  purchaseInvoice,
  sale,
  purchaseReturn,
  salesReturn,
}

class OpenPaymentDocument {
  const OpenPaymentDocument({
    required this.id,
    required this.documentDate,
    required this.currencyId,
    required this.remaining,
    required this.documentKind,
    this.documentNumber,
    this.partyName,
    this.dueDate,
    this.daysOverdue = 0,
    this.branchId,
    this.partyId,
  });
  final int id;
  final DateTime documentDate;
  final int currencyId;
  final Money remaining;
  final PaymentAllocationDocumentKind documentKind;
  final String? documentNumber;
  final String? partyName;
  final DateTime? dueDate;
  final int daysOverdue;
  final int? branchId;
  final int? partyId;
}

class PaymentAllocationDraft {
  const PaymentAllocationDraft({
    required this.kind,
    required this.documentId,
    required this.debtCurrencyId,
    required this.sourceCurrencyId,
    required this.settledAmount,
    required this.sourceAmount,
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

class PaymentAllocationPlan {
  const PaymentAllocationPlan({
    required this.allocations,
    required this.unallocated,
  });
  final List<PaymentAllocationDraft> allocations;
  final Money unallocated;
}

abstract final class PaymentAllocationPlanner {
  static PaymentAllocationPlan allocateOldestFirst({
    required Money payment,
    required Iterable<OpenPaymentDocument> documents,
  }) {
    if (!payment.isPositive)
      throw ArgumentError.value(payment, 'payment', 'must be positive');
    final ordered =
        documents
            .where(
              (d) =>
                  d.currencyId == payment.currencyId &&
                  d.remaining.currencyId == payment.currencyId &&
                  d.remaining.isPositive,
            )
            .toList()
          ..sort((a, b) {
            final date = (a.dueDate ?? a.documentDate).compareTo(
              b.dueDate ?? b.documentDate,
            );
            return date == 0 ? a.id.compareTo(b.id) : date;
          });
    var remaining = payment;
    final allocations = <PaymentAllocationDraft>[];
    for (final doc in ordered) {
      if (!remaining.isPositive) break;
      final settled = doc.remaining <= remaining ? doc.remaining : remaining;
      allocations.add(
        PaymentAllocationDraft(
          kind: PaymentAllocationKind.debt,
          documentId: doc.id,
          documentKind: doc.documentKind,
          paymentLineIndex: 0,
          debtCurrencyId: doc.currencyId,
          sourceCurrencyId: payment.currencyId,
          settledAmount: settled,
          sourceAmount: settled,
        ),
      );
      remaining -= settled;
    }
    return PaymentAllocationPlan(
      allocations: List.unmodifiable(allocations),
      unallocated: remaining,
    );
  }

  static PaymentAllocationDraft explicitFxDebt({
    required int documentId,
    required PaymentAllocationDocumentKind documentKind,
    required Money settledAmount,
    required Money sourceAmount,
    required Decimal exchangeRate,
    int paymentLineIndex = 0,
  }) {
    if (!settledAmount.isPositive || !sourceAmount.isPositive)
      throw ArgumentError('settled and source amounts must be positive');
    if (settledAmount.currencyId == sourceAmount.currencyId)
      throw ArgumentError('FX allocation requires different currencies');
    if (exchangeRate <= Decimal.zero)
      throw ArgumentError.value(
        exchangeRate,
        'exchangeRate',
        'must be positive',
      );
    return PaymentAllocationDraft(
      kind: PaymentAllocationKind.debt,
      documentId: documentId,
      documentKind: documentKind,
      paymentLineIndex: paymentLineIndex,
      debtCurrencyId: settledAmount.currencyId,
      sourceCurrencyId: sourceAmount.currencyId,
      settledAmount: settledAmount,
      sourceAmount: sourceAmount,
      exchangeRate: exchangeRate,
    );
  }

  static PaymentAllocationDraft calculateFxDebt({
    required int documentId,
    required PaymentAllocationDocumentKind documentKind,
    required Money sourceAmount,
    required int debtCurrencyId,
    required Decimal exchangeRate,
    required MoneyRounding debtCurrencyRounding,
    int paymentLineIndex = 0,
  }) {
    if (sourceAmount.currencyId == debtCurrencyId)
      throw ArgumentError('FX allocation requires different currencies');
    final settled = sourceAmount
        .convert(rate: exchangeRate, toCurrencyId: debtCurrencyId)
        .rounded(debtCurrencyRounding);
    return explicitFxDebt(
      documentId: documentId,
      documentKind: documentKind,
      settledAmount: settled,
      sourceAmount: sourceAmount,
      exchangeRate: exchangeRate,
      paymentLineIndex: paymentLineIndex,
    );
  }

  static PaymentAllocationDraft advance({
    required Money amount,
    int paymentLineIndex = 0,
  }) {
    if (!amount.isPositive)
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    return PaymentAllocationDraft(
      kind: PaymentAllocationKind.advance,
      documentId: null,
      documentKind: null,
      paymentLineIndex: paymentLineIndex,
      debtCurrencyId: amount.currencyId,
      sourceCurrencyId: amount.currencyId,
      settledAmount: amount,
      sourceAmount: amount,
    );
  }
}
