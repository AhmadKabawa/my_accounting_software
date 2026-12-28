import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:decimal/decimal.dart';

import 'opening_models.dart';

class OpeningStockLine {
  const OpeningStockLine(this.variant, this.quantity, this.cost, this.currency);
  final OpeningVariant variant;
  final Decimal quantity;
  final Money cost;
  final OpeningCurrency currency;
}

sealed class OpeningCommand {
  const OpeningCommand(this.target, this.date);
  final OpeningOption target;
  final DateTime date;
  OpeningStep get step;
  Iterable<Object> get keys;
}

final class OpeningStock extends OpeningCommand {
  OpeningStock(super.target, super.date, Iterable<OpeningStockLine> lines)
    : lines = List.unmodifiable(lines);
  final List<OpeningStockLine> lines;

  @override
  OpeningStep get step => OpeningStep.stock;
  @override
  Iterable<Object> get keys =>
      lines.map((line) => (step, target.id, line.variant.id));

  Map<int, Money> get totals {
    final totals = <int, Money>{};
    for (final line in lines) {
      final id = line.currency.id;
      totals[id] =
          (totals[id] ?? Money.zero(id)) + line.cost.times(line.quantity);
    }
    return totals;
  }
}

final class OpeningCash extends OpeningCommand {
  const OpeningCash(
    super.target,
    super.date,
    this.amount,
    this.currency,
    this.notes,
  );
  final Money amount;
  final OpeningCurrency currency;
  final String notes;

  @override
  OpeningStep get step => OpeningStep.cash;
  @override
  Iterable<Object> get keys => [(step, target.id)];
}

final class OpeningParty extends OpeningCommand {
  const OpeningParty(
    super.target,
    super.date,
    this.amount,
    this.currency,
    this.kind,
  );
  final Money amount;
  final OpeningCurrency currency;
  final OpeningKind kind;

  @override
  OpeningStep get step => kind.step;
  @override
  Iterable<Object> get keys => [(target.id, currency.id, kind)];
}
