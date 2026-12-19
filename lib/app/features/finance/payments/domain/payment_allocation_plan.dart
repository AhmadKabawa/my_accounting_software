import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

enum PaymentAllocationKind { debt, advance }

class OpenPaymentDocument {
  const OpenPaymentDocument({
    required this.id,
    required this.documentDate,
    required this.currencyId,
    required this.remaining,
  });

  final int id;
  final DateTime documentDate;
  final int currencyId;
  final Money remaining;
}

class PaymentAllocationDraft {
  const PaymentAllocationDraft({
    required this.kind,
    required this.documentId,
    required this.debtCurrencyId,
    required this.sourceCurrencyId,
    required this.settledAmount,
    required this.sourceAmount,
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

class PaymentAllocationPlan {
  const PaymentAllocationPlan({
    required this.allocations,
    required this.unallocated,
  });

  final List<PaymentAllocationDraft> allocations;
  final Money unallocated;
}

/// Feature/domain-owned allocation rules. This class never posts payments or
/// updates party balances; post_payment remains the sole posting authority.
abstract final class PaymentAllocationPlanner {
  /// Applies a same-currency payment to eligible debts oldest-first. Documents
  /// in other currencies are intentionally skipped; cross-currency allocation
  /// requires an explicit settled amount, source amount and positive FX rate.
  static PaymentAllocationPlan allocateOldestFirst({
    required Money payment,
    required Iterable<OpenPaymentDocument> documents,
  }) {
    if (!payment.isPositive) {
      throw ArgumentError.value(payment, 'payment', 'must be positive');
    }
    final ordered = documents
        .where(
          (document) =>
              document.currencyId == payment.currencyId &&
              document.remaining.currencyId == payment.currencyId &&
              document.remaining.isPositive,
        )
        .toList()
      ..sort((a, b) {
        final byDate = a.documentDate.compareTo(b.documentDate);
        return byDate == 0 ? a.id.compareTo(b.id) : byDate;
      });

    var remaining = payment;
    final allocations = <PaymentAllocationDraft>[];
    for (final document in ordered) {
      if (!remaining.isPositive) break;
      final settled = document.remaining <= remaining
          ? document.remaining
          : remaining;
      allocations.add(
        PaymentAllocationDraft(
          kind: PaymentAllocationKind.debt,
          documentId: document.id,
          debtCurrencyId: document.currencyId,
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

  /// Validates a user-entered cross-currency allocation without guessing the
  /// exchange-rate direction or recalculating server-owned debt balances.
  static PaymentAllocationDraft explicitFxDebt({
    required int documentId,
    required Money settledAmount,
    required Money sourceAmount,
    required Decimal exchangeRate,
  }) {
    if (!settledAmount.isPositive || !sourceAmount.isPositive) {
      throw ArgumentError('settled and source amounts must be positive');
    }
    if (settledAmount.currencyId == sourceAmount.currencyId) {
      throw ArgumentError('FX allocation requires different currencies');
    }
    if (exchangeRate <= Decimal.zero) {
      throw ArgumentError.value(exchangeRate, 'exchangeRate', 'must be positive');
    }
    return PaymentAllocationDraft(
      kind: PaymentAllocationKind.debt,
      documentId: documentId,
      debtCurrencyId: settledAmount.currencyId,
      sourceCurrencyId: sourceAmount.currencyId,
      settledAmount: settledAmount,
      sourceAmount: sourceAmount,
      exchangeRate: exchangeRate,
    );
  }

  static PaymentAllocationDraft advance({
    required Money amount,
  }) {
    if (!amount.isPositive) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    return PaymentAllocationDraft(
      kind: PaymentAllocationKind.advance,
      documentId: null,
      debtCurrencyId: amount.currencyId,
      sourceCurrencyId: amount.currencyId,
      settledAmount: amount,
      sourceAmount: amount,
    );
  }
}
