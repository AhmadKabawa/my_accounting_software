import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/features/costs/domain/cost_fx_quote.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final quote = CostFxQuote.fromJson(2, {
    'quote': '144',
    'side': 'SELL',
    'source': 'approved',
    'is_stale': true,
    'default_side': 'SELL',
    'buy_quote': '142',
    'book_quote': '143',
    'sell_quote': '144',
    'min_quote': '141.12',
    'max_quote': '146.88',
    'max_deviation_percent': '2',
  });
  final options = quote.options!;

  test(
    'the policy side and each approved selection compute the base equivalent',
    () {
      expect(quote.equivalent('1440', 1)?.amount, Decimal.fromInt(10));
      for (final side in options.quotes.keys) {
        final selected = quote.selected(options.approved(side), '');
        expect(selected?.side, side.code);
        expect(
          selected
              ?.equivalent(
                (options.quotes[side]! * Decimal.fromInt(10)).toString(),
                1,
              )
              ?.amount,
          Decimal.fromInt(10),
        );
      }
    },
  );

  test(
    'manual cost quote allows an empty reason and respects server bounds',
    () {
      CostFxQuote? manual(String value) =>
          quote.selected(options.typed(value, FxRateSide.sell), '');
      expect(manual('146.88')?.side, 'MANUAL');
      expect(manual('146.88')?.manualReason, isNull);
      expect(
        manual('146.88')?.equivalent('1468.8', 1)?.amount,
        Decimal.fromInt(10),
      );
      expect(manual('146.8801'), isNull);
      expect(manual('141.1199'), isNull);
      expect(manual('143')?.side, 'BOOK');
    },
  );
  test(
    'an unreferenced manual quote computes the cost without a book quote',
    () {
      final manual = CostFxQuote.withoutReference(
        2,
        const FxRateSelection(FxRateSide.manual, '144'),
        '',
      );
      expect(manual?.bookQuote, isNull);
      expect(manual?.manualReason, isNull);
      expect(manual?.equivalent('1440', 1)?.amount, Decimal.fromInt(10));
      expect(
        CostFxQuote.withoutReference(
          2,
          const FxRateSelection(FxRateSide.manual, '0'),
          '',
        ),
        isNull,
      );
    },
  );
}
