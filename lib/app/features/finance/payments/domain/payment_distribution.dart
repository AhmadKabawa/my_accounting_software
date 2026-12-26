import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';

class PaymentEntry {
  PaymentEntry({
    this.account,
    this.text = '',
    this.method = PaymentMethod.cash,
  });
  FinancialAccountOption? account;
  String text;
  PaymentMethod method;
  String? reference, notes;
  final sources = <int, String>{};
  Money get amount =>
      Money(Decimal.tryParse(text) ?? Decimal.zero, account!.currencyId);
}

typedef Doc = OpenPaymentDocument;
typedef Allocation = PaymentVoucherAllocationDraft;

class InvalidAllocation extends ArgumentError {
  InvalidAllocation(this.line, this.documentId, {this.invalidInput = false})
    : super('Invalid document allocation');
  final PaymentEntry line;
  final int documentId;
  final bool invalidInput;
}

enum PaymentSummaryProblem { overAllocated, fxRequired, unallocatedRefund }

typedef PaymentSummaryAmounts = ({
  Map<int, Money> before,
  Map<int, Money> paid,
  Map<int, Money> applied,
  Map<int, Money> advance,
  Map<int, Money> after,
  PaymentSummaryProblem? problem,
});

class PaymentDistribution {
  PaymentDistribution(
    this.type,
    this.base,
    this.rounding,
    this.quotes,
    this.policy,
  );
  final PaymentVoucherType type;
  final int base;
  final Map<int, MoneyRounding> rounding;
  final Map<(int, String), PaymentExchangeRate> quotes;
  final Map<String, String> policy;
  String get operation =>
      type == PaymentVoucherType.customerReceipt ? 'RECEIPT' : 'PAYMENT';
  String get lineSide => policy['${operation}_LOCAL']!;
  Decimal rate(int from, int to) {
    if (from == to) return Decimal.one;
    final receipt = type == PaymentVoucherType.customerReceipt;
    Decimal quote(int id, String side) =>
        id == base ? Decimal.one : quotes[(id, side)]!.rate;
    // Migration 66 reverses the source side only for local-to-local payments.
    final side = !receipt && from != base && to != base
        ? switch (lineSide) {
            'SELL' => 'BUY',
            'BUY' => 'SELL',
            _ => lineSide,
          }
        : lineSide;
    final source = quote(from, side);
    final target = quote(to, policy['${operation}_USD']!);
    return (target / source).toDecimal(scaleOnInfinitePrecision: 24);
  }

  PaymentSummaryAmounts summarize(
    List<PaymentEntry> lines,
    List<Doc> documents,
    List<PartyBalance> balances, {
    required bool customerRefund,
  }) {
    final paid = <int, Money>{};
    final applied = <int, Money>{};
    final advance = <int, Money>{};
    final before = {
      for (final balance in balances) balance.currencyId: balance.balance,
    };

    void add(Map<int, Money> totals, Money amount) {
      totals.update(
        amount.currencyId,
        (current) => current + amount,
        ifAbsent: () => amount,
      );
    }

    for (final line in lines) {
      if (line.account != null) add(paid, line.amount);
    }
    PaymentSummaryProblem? problem;
    try {
      for (final allocation in distribute(lines, documents)) {
        add(
          allocation.kind == PaymentAllocationKind.advance ? advance : applied,
          allocation.settledAmount,
        );
      }
    } on ArgumentError {
      problem = PaymentSummaryProblem.overAllocated;
    } catch (_) {
      problem = PaymentSummaryProblem.fxRequired;
    }
    final refund = type == PaymentVoucherType.refund;
    if (refund && advance.isNotEmpty) {
      problem = PaymentSummaryProblem.unallocatedRefund;
    }
    final after = {...before};
    final outgoing =
        type == PaymentVoucherType.supplierPayment ||
        (refund && customerRefund);
    for (final amount in [...applied.values, ...advance.values]) {
      if (before.containsKey(amount.currencyId)) {
        add(after, outgoing ? amount : -amount);
      }
    }
    return (
      before: Map.unmodifiable(before),
      paid: Map.unmodifiable(paid),
      applied: Map.unmodifiable(applied),
      advance: Map.unmodifiable(advance),
      after: Map.unmodifiable(after),
      problem: problem,
    );
  }

  List<Allocation> distribute(
    List<PaymentEntry> lines,
    List<Doc> documents, {
    bool auto = false,
  }) {
    final result = <Allocation>[];
    final left = {for (final d in documents) d.id: d.remaining};
    final ordered = [...documents]
      ..sort((a, b) {
        final c = (a.dueDate ?? a.documentDate).compareTo(
          b.dueDate ?? b.documentDate,
        );
        return c == 0 ? a.id.compareTo(b.id) : c;
      });
    for (final (index, line) in lines.indexed) {
      if (!auto && line.sources.keys.any((id) => !left.containsKey(id)))
        throw ArgumentError('document no longer open');
      if (auto) line.sources.clear();
      if (line.account == null) continue;
      var available = line.amount;
      final from = available.currencyId;
      for (final d in ordered) {
        final to = d.currencyId;
        if (type == PaymentVoucherType.refund && from != to) continue;
        final raw = line.sources[d.id]?.trim() ?? '';
        if (!auto && (raw.isEmpty || Decimal.tryParse(raw) == Decimal.zero))
          continue;
        if (!auto && (Decimal.tryParse(raw) ?? Decimal.zero) <= Decimal.zero)
          throw InvalidAllocation(line, d.id, invalidInput: true);
        final fx = rate(from, to);
        final remaining = left[d.id]!;
        var source = Money(
          Decimal.tryParse(line.sources[d.id] ?? '') ?? Decimal.zero,
          from,
        );
        if (auto) {
          if (!available.isPositive) break;
          if (!remaining.isPositive) continue;
          final cap = Money(
            (remaining.amount / fx).toDecimal(scaleOnInfinitePrecision: 24),
            from,
          ).rounded(rounding[from]!);
          source = cap < available ? cap : available;
        }
        if (!source.isPositive) continue;
        final settled = from == to
            ? source
            : source.convert(rate: fx, toCurrencyId: to).rounded(rounding[to]!);
        if (auto && (!settled.isPositive || settled > remaining)) continue;
        if (source > available || settled > remaining || !settled.isPositive)
          throw InvalidAllocation(line, d.id);
        if (auto) line.sources[d.id] = source.toPlainString();
        left[d.id] = remaining - settled;
        available -= source;
        result.add(
          Allocation(
            kind: type == PaymentVoucherType.refund
                ? PaymentAllocationKind.refund
                : PaymentAllocationKind.debt,
            documentId: d.id,
            documentKind: d.documentKind,
            paymentLineIndex: index,
            debtCurrencyId: to,
            sourceCurrencyId: from,
            sourceAmount: source,
            settledAmount: settled,
            exchangeRate: from == to ? null : fx,
          ),
        );
      }
      if (available.isPositive)
        result.add(
          Allocation(
            kind: PaymentAllocationKind.advance,
            paymentLineIndex: index,
            debtCurrencyId: from,
            sourceCurrencyId: from,
            sourceAmount: available,
            settledAmount: available,
          ),
        );
    }
    return result;
  }
}
