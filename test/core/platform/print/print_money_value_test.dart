import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    final value = PrintMoneyValue(
      Money.parse('12.5', 1),
      display,
    );
    expect(value.approximate, isFalse);
    expect(value.format(), isNot(startsWith('≈ ')));
  });
}
