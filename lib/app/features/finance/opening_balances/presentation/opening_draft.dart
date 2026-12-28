import 'package:accounting_software/app/core/foundation/money/money.dart';

import '../domain/opening_command.dart';
import '../domain/opening_models.dart';

enum OpeningField { target, date, amount, currency, kind, stock }

typedef OpeningCell = ({OpeningVariant variant, String quantity, String cost});

class OpeningDraft {
  int? targetId, productId, currencyId;
  DateTime? date;
  OpeningKind? kind;
  String amount = '', notes = '';
  final stock = <int, List<OpeningCell>>{};
  final stockCurrencies = <int, int?>{};

  bool get dirty =>
      targetId != null ||
      date != null ||
      currencyId != null ||
      kind != null ||
      amount.trim().isNotEmpty ||
      notes.trim().isNotEmpty ||
      stock.values.any((cells) => cells.isNotEmpty);

  ({OpeningCommand? command, Set<OpeningField> errors}) check(
    OpeningStep step,
    OpeningLookups data,
    bool Function(int?) operates,
  ) {
    final target = data.targets
        .where((option) => option.id == targetId)
        .firstOrNull;
    final errors = <OpeningField>{
      if (target == null || !operates(target.branchId)) OpeningField.target,
      if (date == null) OpeningField.date,
    };
    if (step == OpeningStep.stock) {
      final lines = <OpeningStockLine>[];
      for (final entry in stock.entries) {
        final currency = data.currency(stockCurrencies[entry.key]);
        for (final cell in entry.value) {
          final quantity = openingPositiveDecimal(cell.quantity);
          final cost = openingPositiveDecimal(cell.cost);
          if (currency == null || quantity == null || cost == null) {
            errors.add(OpeningField.stock);
          } else {
            lines.add(
              OpeningStockLine(
                cell.variant,
                quantity,
                Money(cost, currency.id),
                currency,
              ),
            );
          }
        }
      }
      if (lines.isEmpty ||
          lines.map((line) => line.variant.id).toSet().length != lines.length) {
        errors.add(OpeningField.stock);
      }
      return (
        command: errors.isEmpty ? OpeningStock(target!, date!, lines) : null,
        errors: errors,
      );
    }
    final currency = data.currency(
      step == OpeningStep.cash ? target?.currencyId : currencyId,
    );
    if (currency == null) errors.add(OpeningField.currency);
    final value = openingPositiveDecimal(
      amount,
      fractionDigits: currency?.decimalPlaces.clamp(0, 4) ?? 4,
    );
    if (value == null) errors.add(OpeningField.amount);
    if (step != OpeningStep.cash && kind?.step != step) {
      errors.add(OpeningField.kind);
    }
    if (errors.isNotEmpty) return (command: null, errors: errors);
    final money = Money(value!, currency!.id);
    final command = step == OpeningStep.cash
        ? OpeningCash(target!, date!, money, currency, notes.trim())
        : OpeningParty(target!, date!, money, currency, kind!);
    return (command: command, errors: errors);
  }
}
