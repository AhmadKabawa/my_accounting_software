import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/models/exchange_rate_model.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/validation/exchange_rate_draft_validator.dart';

void main() {
  test('exchange rate model preserves the decimal string and direction', () {
    final model = ExchangeRateModel.fromJson({
      'id': 4,
      'from_currency_id': 1,
      'to_currency_id': 2,
      'rate': '123.45678901',
      'rate_date': '2026-12-10T00:00:00Z',
      'source': 'manual',
      'note': 'daily rate',
      'is_approved': false,
      'created_by': 'user-1',
      'created_at': '2026-12-10T00:00:00Z',
    });
    final rate = model.toEntity();
    expect(rate.fromCurrencyId, 1);
    expect(rate.toCurrencyId, 2);
    expect(rate.rate, '123.45678901');
    expect(rate.isApproved, isFalse);
  });
  test('rate accepts positive Decimal values through eight places only', () {
    expect(ExchangeRateDraftValidator.rate('1'), isNull);
    expect(ExchangeRateDraftValidator.rate('0.12345678'), isNull);
    expect(
      ExchangeRateDraftValidator.rate('0'),
      ExchangeRateValidationIssue.nonPositive,
    );
    expect(
      ExchangeRateDraftValidator.rate('-1'),
      ExchangeRateValidationIssue.nonPositive,
    );
    expect(
      ExchangeRateDraftValidator.rate('1.123456789'),
      ExchangeRateValidationIssue.precision,
    );
    expect(
      ExchangeRateDraftValidator.rate('1234567890123'),
      ExchangeRateValidationIssue.tooLarge,
    );
  });
  test('pair, manual note and date are validated', () {
    expect(
      ExchangeRateDraftValidator.pair(null, 2),
      ExchangeRateValidationIssue.fromRequired,
    );
    expect(
      ExchangeRateDraftValidator.pair(1, null),
      ExchangeRateValidationIssue.toRequired,
    );
    expect(
      ExchangeRateDraftValidator.pair(1, 1),
      ExchangeRateValidationIssue.sameCurrencies,
    );
    expect(ExchangeRateDraftValidator.pair(1, 2), isNull);
    expect(
      ExchangeRateDraftValidator.note(source: 'manual', note: ' '),
      ExchangeRateValidationIssue.manualNoteRequired,
    );
    expect(ExchangeRateDraftValidator.note(source: 'bank', note: null), isNull);
    expect(
      ExchangeRateDraftValidator.date(null),
      ExchangeRateValidationIssue.dateRequired,
    );
  });
}
