import 'package:decimal/decimal.dart';

enum ExchangeRateValidationIssue {
  requiredRate,
  nonPositive,
  precision,
  tooLarge,
  fromRequired,
  toRequired,
  sameCurrencies,
  inactiveCurrency,
  manualNoteRequired,
  dateRequired,
}

abstract final class ExchangeRateDraftValidator {
  static ExchangeRateValidationIssue? rate(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return ExchangeRateValidationIssue.requiredRate;
    try {
      final d = Decimal.parse(s);
      final parts = s.replaceFirst('-', '').split('.');
      if (d <= Decimal.zero) return ExchangeRateValidationIssue.nonPositive;
      if (parts.length > 1 && parts.last.length > 8)
        return ExchangeRateValidationIssue.precision;
      if (parts.first.length > 12) return ExchangeRateValidationIssue.tooLarge;
      return null;
    } catch (_) {
      return ExchangeRateValidationIssue.nonPositive;
    }
  }

  static ExchangeRateValidationIssue? pair(int? from, int? to) {
    if (from == null) return ExchangeRateValidationIssue.fromRequired;
    if (to == null) return ExchangeRateValidationIssue.toRequired;
    if (from == to) return ExchangeRateValidationIssue.sameCurrencies;
    return null;
  }

  static ExchangeRateValidationIssue? currencies({
    required int? from,
    required int? to,
    required bool fromActive,
    required bool toActive,
  }) {
    if (from == null || to == null || from == to)
      return ExchangeRateValidationIssue.sameCurrencies;
    if (!fromActive || !toActive)
      return ExchangeRateValidationIssue.inactiveCurrency;
    return null;
  }

  static ExchangeRateValidationIssue? note({
    required String source,
    required String? note,
  }) => source == 'manual' && (note?.trim().isEmpty ?? true)
      ? ExchangeRateValidationIssue.manualNoteRequired
      : null;
  static ExchangeRateValidationIssue? date(DateTime? value) =>
      value == null ? ExchangeRateValidationIssue.dateRequired : null;
}
