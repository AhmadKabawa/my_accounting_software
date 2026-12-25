import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/cost_fx_quote.dart';

void main() {
  final quote = CostFxQuote(
    currencyId: 2, quote: Decimal.parse('150'), bookQuote: Decimal.parse('152'),
    side: 'BUY', source: 'APPROVED', stale: true,
    maxDeviationPercent: Decimal.fromInt(2),
  );
  test('approved equivalent uses the book quote, not the side', () {
    expect(quote.equivalent('1520', 1)?.amount, Decimal.fromInt(10));
  });
  test('manual quote requires reason and respects exact deviation boundary', () {
    final manual = quote.manual('153', 'verified');
    expect(manual?.side, 'MANUAL');
    expect(manual?.manualReason, 'verified');
    expect(manual?.stale, isTrue);
    expect(manual?.equivalent('1530', 1)?.amount, Decimal.fromInt(10));
    expect(quote.manual('153.0001', 'verified'), isNull);
    expect(quote.manual('146.9999', 'verified'), isNull);
    expect(quote.manual('150', ' '), isNull);
  });
}
