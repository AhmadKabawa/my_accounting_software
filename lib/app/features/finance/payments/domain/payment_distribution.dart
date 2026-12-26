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
  final sources = <int, String>{};
  Money get amount =>
      Money(Decimal.tryParse(text) ?? Decimal.zero, account!.currencyId);
}

typedef Doc = OpenPaymentDocument;
typedef Allocation = PaymentVoucherAllocationDraft;

class PaymentDistribution {
  PaymentDistribution(this.type, this.base, this.rounding, this.quotes);
  final PaymentVoucherType type;
  final int base;
  final Map<int, MoneyRounding> rounding;
  final Map<(int, String), PaymentExchangeRate> quotes;
  Decimal rate(int from, int to) {
    if (from == to) return Decimal.one;
    final receipt = type == PaymentVoucherType.customerReceipt;
    Decimal quote(int id, String side) =>
        id == base ? Decimal.one : quotes[(id, side)]!.rate;
    final source = quote(from, !receipt && to != base ? 'BUY' : 'SELL');
    final target = quote(to, receipt ? 'BUY' : 'SELL');
    return (target / source).toDecimal(scaleOnInfinitePrecision: 24);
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
          throw ArgumentError('source');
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
          throw ArgumentError('allocation');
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
