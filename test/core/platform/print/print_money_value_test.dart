import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final (amount, places, label) in [
      ('740', 0, 'ل.س'),
      ('4.80', 2, r'$'),
    ]) {
      testWidgets('approximation precedes $amount and $label in $direction', (
        tester,
      ) async {
        final value = PrintMoneyValue(
          Money.parse(amount, 1),
          CurrencyDisplay(currencyId: 1, decimalPlaces: places, label: label),
          approximate: true,
        );
        final text = value.formatForPrint();
        expect(text, contains('≈ $amount\u00a0$label'));
        final painter = TextPainter(
          text: TextSpan(text: text),
          textDirection: direction,
        )..layout();
        addTearDown(painter.dispose);
        double x(String part) {
          final start = text.indexOf(part);
          return painter
              .getBoxesForSelection(
                TextSelection(
                  baseOffset: start,
                  extentOffset: start + part.length,
                ),
              )
              .first
              .left;
        }

        expect(x('≈'), lessThan(x(amount)));
        expect(x(amount), lessThan(x(label)));
      });
    }
  }
  const display = CurrencyDisplay(
    currencyId: 1,
    decimalPlaces: 2,
    label: 'EUR',
  );

  test('approximate money values are prefixed with the approximation mark', () {
    final value = PrintMoneyValue(
      Money.parse('12.5', 1),
      display,
      approximate: true,
    );
    expect(value.format(), startsWith('≈ '));
  });

  test('original money values are not prefixed', () {
    final value = PrintMoneyValue(Money.parse('12.5', 1), display);
    expect(value.approximate, isFalse);
    expect(value.format(), isNot(startsWith('≈ ')));
  });
}
