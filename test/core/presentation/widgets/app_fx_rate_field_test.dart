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
      final selection = await _pumpField(tester, canManual: true);
      final input = find.byType(TextFormField).first;
      await tester.tap(input);
      await tester.pump();
      expect(
        tester.widget<TextFormField>(input).controller?.selection,
        const TextSelection(baseOffset: 0, extentOffset: 3),
      );
      await tester.enterText(input, '147');
      await tester.pumpAndSettle();
      expect(selection.value.side, FxRateSide.manual);
      expect(find.text('Allowed range 141.12–146.88 (±2%)'), findsOneWidget);
      expect(
        find.text('Enter a rate between 141.12 and 146.88'),
        findsOneWidget,
      );
      expect(find.text('Manual rate reason (optional)'), findsOneWidget);
      await tester.enterText(input, '143');
      await tester.pumpAndSettle();
      expect(selection.value.side, FxRateSide.book);
      expect(find.text('Manual rate reason (optional)'), findsNothing);
    },
  );

  testWidgets('read-only number still allows selecting any approved side', (
    tester,
  ) async {
    final selection = await _pumpField(tester, canManual: false);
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
    await tester.tap(find.byType(PopupMenuButton<FxRateSide>));
    await tester.pumpAndSettle();
    expect(find.text('Book 143'), findsOneWidget);
    expect(find.text('Sell 144'), findsOneWidget);
    await tester.tap(find.text('Buy 142'));
    await tester.pumpAndSettle();
    expect(selection.value.side, FxRateSide.buy);
    expect(selection.value.text, '142');
  });
}

Future<ValueNotifier<FxRateSelection>> _pumpField(
  WidgetTester tester, {
  required bool canManual,
}) async {
  useTranslations(const Locale('en'));
  final selection = ValueNotifier(_rates.approved(_rates.defaultSide));
  addTearDown(selection.dispose);
  await tester.pumpWidget(
    buildTestApp(
      locale: const Locale('en'),
      home: Scaffold(
        body: ValueListenableBuilder<FxRateSelection>(
          valueListenable: selection,
          builder: (_, value, _) => AppFxRateField(
            baseLabel: 'USD',
            options: _rates,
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
