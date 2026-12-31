import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

enum Span {
  day, month, year;

  Window at(DateTime date) {
    final y = date.year, m = date.month;
    return switch (this) {
      day => Window(DateTime(y, m, date.day), DateTime(y, m, date.day)),
      month => Window(DateTime(y, m), DateTime(y, m + 1, 0)),
      year => Window(DateTime(y), DateTime(y, 12, 31)),
    };
  }

  DateTime previous(DateTime date) {
    final start = at(date).start;
    return DateTime(start.year, start.month, start.day - 1);
  }
}

class Window {
  const Window(this.start, this.end);
  final DateTime start, end;

  DateTime get until => DateTime(end.year, end.month, end.day + 1);
  bool contains(DateTime day) => !day.isBefore(start) && day.isBefore(until);
}

enum Topic {
  balances, income, sales, vouchers, movement, stock, valuation;

  bool get current => this == balances || this == stock || this == valuation;
}

enum Measure {
  cash, bank, revenue, expense, sales, margin, received, paid,
  reversedIn, reversedOut, sold, purchased, stock, valuation,
  balance, income;
}

class Entry {
  const Entry.money(this.measure, Money value, {this.label, this.day})
      : money = value, quantity = null, unit = null, unresolved = null;
  const Entry.quantity(this.measure, Decimal value, this.unit, this.label,
      {this.unresolved})
      : assert((unit == null) != (unresolved == null)),
        money = null, quantity = value, day = null;

  final Measure measure;
  final Money? money;
  final Decimal? quantity;
  final String? unit, label;
  final int? unresolved;
  final DateTime? day;

  Object get dimension => (measure, money?.currencyId, unit, unresolved);

  Entry minus(Entry other) {
    if (dimension != other.dimension) throw ArgumentError();
    return money != null
        ? Entry.money(measure, money! - other.money!)
        : Entry.quantity(measure, quantity! - other.quantity!, unit, null, unresolved: unresolved);
  }
}

class Breakdown {
  Breakdown(this.rows, {this.limited = false, this.incomplete = const {}})
      : totals = summarize(rows.where((r) => !incomplete.contains(r.measure)));

  final bool limited;
  final Set<Measure> incomplete;

  final List<Entry> rows;
  final List<Entry> totals;

  static List<Entry> summarize(Iterable<Entry> rows) {
    final sums = <(Measure, int), Money>{};
    final quantities = <(Measure, String?, int?), Decimal>{};
    for (final row in rows) {
      final measure = switch (row.measure) {
        Measure.cash || Measure.bank => Measure.balance,
        Measure.revenue || Measure.expense => Measure.income,
        _ => row.measure,
      };
      if (row.money case final amount?) {
        final key = (measure, amount.currencyId);
        final signed = row.measure == Measure.expense ? -amount : amount;
        sums.update(key, (old) => old + signed, ifAbsent: () => signed);
      } else {
        final key = (measure, row.unit, row.unresolved);
        quantities.update(key, (old) => old + row.quantity!,
            ifAbsent: () => row.quantity!);
      }
    }
    return [
      for (final e in sums.entries) Entry.money(e.key.$1, e.value),
      for (final e in quantities.entries)
        Entry.quantity(e.key.$1, e.value, e.key.$2, null, unresolved: e.key.$3),
    ];
  }
}

/// One converted native subtotal per source. Never sum a partial FX response.
Money? consolidated(
  Iterable<Money> native,
  int target,
  Money? Function(Money) lookup,
) {
  if (native.isEmpty) return null;
  var total = Money.zero(target);
  for (final source in native) {
    final converted = source.currencyId == target ? source : lookup(source);
    if (converted == null || converted.currencyId != target) return null;
    total += converted;
  }
  return total;
}

extension BreakdownDays on Breakdown {
  Map<DateTime, List<Entry>> get byDay {
    final days = <DateTime, List<Entry>>{};
    for (final row in rows) {
      if (row.day case final day?) (days[day] ??= []).add(row);
    }
    return {
      for (final day in days.keys.toList()..sort((a, b) => b.compareTo(a)))
        day: [
          if (days[day]!.first.measure == Measure.revenue) ...days[day]!,
          ...Breakdown.summarize(days[day]!),
        ],
    };
  }
}

List<Entry> differences(Breakdown selected, Breakdown reference) {
  final prior = {for (final row in reference.totals) row.dimension: row};
  return [
    for (final row in selected.totals)
      if (prior[row.dimension] case final other?) row.minus(other),
  ];
}
