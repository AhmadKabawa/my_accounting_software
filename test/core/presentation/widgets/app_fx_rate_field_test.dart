import 'package:accounting_software/app/core/foundation/formatters/fx_rate_input_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_field.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/localized_app.dart';

final _rates = FxRateOptions.fromJson({
  'default_side': 'SELL',
  'rate_id': 7,
  'buy_quote': '142.00000000',
  'book_quote': '143',
  'sell_quote': '144',
  'min_quote': '141.12',
  'max_quote': '146.88',
  'max_deviation_percent': '2',
});

void main() {
  test('quote formatting and manual bounds preserve decimal precision', () {
    expect(formatFxRate('142.00000000'), '142');
    expect(formatFxRate('142.50000000'), '142.5');
    expect(_rates.approved(_rates.defaultSide).amount, Decimal.fromInt(144));
    for (final side in _rates.quotes.keys) {
      final value = _rates.approved(side);
      expect(_rates.typed(value.text, FxRateSide.manual).side, side);
      expect(_rates.accepts(value, canManual: false), isTrue);
    }
    for (final rate in ['141.12', '146.88']) {
      expect(
        _rates.accepts(_rates.typed(rate, FxRateSide.sell), canManual: true),
        isTrue,
      );
      expect(
        _rates.accepts(_rates.typed(rate, FxRateSide.sell), canManual: false),
        isFalse,
      );
    }
    for (final rate in ['141.1199', '146.8801', '']) {
      expect(
        _rates.accepts(_rates.typed(rate, FxRateSide.manual), canManual: true),
        isFalse,
      );
    }
  });

  testWidgets(
    'typing selects the rate, shows the limits and clears manual when restored',
    (tester) async {
      final selection = await _pumpField(
        tester,
        canManual: true,
        options: _rates,
      );
      final input = find.byType(TextFormField).first;
      await tester.tap(input);
      await tester.pump();
      expect(
        tester.widget<TextFormField>(input).controller?.selection,
        const TextSelection(baseOffset: 0, extentOffset: 3),
      );
      await tester.enterText(input, '١٤٧');
      await tester.pumpAndSettle();
      expect(selection.value?.side, FxRateSide.manual);
      expect(find.text('Allowed range 141.12–146.88 (±2%)'), findsOneWidget);
      expect(
        find.text('Enter a rate between 141.12 and 146.88'),
        findsOneWidget,
      );
      expect(find.text('Manual rate reason (optional)'), findsOneWidget);
      await tester.enterText(input, '143');
      await tester.pumpAndSettle();
      expect(selection.value?.side, FxRateSide.book);
      expect(find.text('Manual rate reason (optional)'), findsNothing);
    },
  );

  testWidgets('read-only number still allows selecting any approved side', (
    tester,
  ) async {
    final selection = await _pumpField(
      tester,
      canManual: false,
      options: _rates,
    );
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text,
      '144',
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).readOnly,
      isTrue,
    );
    expect(
      find.text(
        'You can choose an approved side. Typing a manual rate requires permission.',
      ),
      findsOneWidget,
    );
    for (final (label, side, quote) in [
      ('Buy 142', FxRateSide.buy, '142'),
      ('Book 143', FxRateSide.book, '143'),
      ('Sell 144', FxRateSide.sell, '144'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(selection.value?.side, side);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller
            ?.text,
        quote,
      );
    }
  });
  test('thousands separators group the integer part only', () {
    expect(FxRateInputFormatter.group('14000.12345'), '14,000.12345');
    expect(FxRateInputFormatter.group('1234567'), '1,234,567');
    expect(FxRateInputFormatter.ungroup('14٬000,5'), '140005');
    final typed = const FxRateInputFormatter().formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '١٤٠٠٠',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    expect(typed.text, '14,000');
    expect(typed.selection.baseOffset, 6);
  });

  testWidgets('a missing quote still shows an editable manual rate', (
    tester,
  ) async {
    final selection = await _pumpField(tester, canManual: true, options: null);
    expect(
      find.text('No approved exchange rate for this date.'),
      findsOneWidget,
    );
    expect(find.text('Add exchange rate'), findsOneWidget);
    final input = find.byType(TextFormField).first;
    await tester.enterText(input, '144');
    await tester.pumpAndSettle();
    expect(selection.value?.side, FxRateSide.manual);
    expect(selection.value?.isValidManual, isTrue);
    expect(find.text('Manual rate reason (optional)'), findsOneWidget);
    expect(find.textContaining('No reference is available'), findsOneWidget);
    await tester.enterText(input, '0');
    await tester.pumpAndSettle();
    expect(selection.value?.isValidManual, isFalse);
    expect(find.textContaining('Enter a positive rate'), findsOneWidget);
  });

  testWidgets(
    'a legacy approved quote remains visible without a missing-rate message',
    (tester) async {
      await _pumpField(
        tester,
        options: null,
        canManual: true,
        legacyRate: const FxRateSelection(FxRateSide.sell, '144'),
      );
      final number = tester.widget<EditableText>(find.byType(EditableText));
      expect(number.controller.text, '144');
      expect(number.readOnly, isTrue);
      expect(find.text('Sell'), findsOneWidget);
      expect(
        find.text('No approved exchange rate for this date.'),
        findsNothing,
      );
    },
  );
}

Future<ValueNotifier<FxRateSelection?>> _pumpField(
  WidgetTester tester, {
  required bool canManual,
  FxRateOptions? options,
  FxRateSelection? legacyRate,
}) async {
  useTranslations(const Locale('en'));
  final selection = ValueNotifier<FxRateSelection?>(null);
  addTearDown(selection.dispose);
  await tester.pumpWidget(
    buildTestApp(
      locale: const Locale('en'),
      home: Scaffold(
        body: ValueListenableBuilder<FxRateSelection?>(
          valueListenable: selection,
          builder: (_, value, _) => AppFxRateField(
            baseLabel: 'USD',
            options: options,
            legacyRate: legacyRate,
            onAddRate: () {},
            selection: value,
            reason: '',
            canManual: canManual,
            onChanged: (next) => selection.value = next,
            onReasonChanged: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return selection;
}
