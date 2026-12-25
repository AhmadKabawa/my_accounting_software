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
  quoteOrder,
  currencyRequired,
}

abstract final class ExchangeRateDraftValidator {
  static ExchangeRateValidationIssue? rate(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return ExchangeRateValidationIssue.requiredRate;
    try {
      final d = Decimal.parse(s);
      final parts = s.replaceFirst('-', '').split('.');
      if (d <= Decimal.zero) return ExchangeRateValidationIssue.nonPositive;
      if (parts.length > 1 && parts.last.length > 8) {
        return ExchangeRateValidationIssue.precision;
      }
      if (parts.first.length > 12) return ExchangeRateValidationIssue.tooLarge;
      return null;
    } catch (_) {
      return ExchangeRateValidationIssue.nonPositive;
    }
  }

  static Decimal? bookMidpoint(String buy, String sell) {
    if (rate(buy) != null || rate(sell) != null) return null;
    final left = Decimal.parse(buy.trim());
    final right = Decimal.parse(sell.trim());
    if (left > right) return null;
    return ((left + right) / Decimal.fromInt(2)).toDecimal().round(scale: 8);
  }

  static ExchangeRateValidationIssue? quoteOrder({
    required String buy,
    required String book,
    required String sell,
  }) {
    final buyIssue = rate(buy);
    if (buyIssue != null) return buyIssue;
    final bookIssue = rate(book);
    if (bookIssue != null) return bookIssue;
    final sellIssue = rate(sell);
    if (sellIssue != null) return sellIssue;
    if (Decimal.parse(buy.trim()) > Decimal.parse(book.trim()) ||
        Decimal.parse(book.trim()) > Decimal.parse(sell.trim())) {
      return ExchangeRateValidationIssue.quoteOrder;
    }
    return null;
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
    if (from == null || to == null || from == to) {
      return ExchangeRateValidationIssue.sameCurrencies;
    }
    if (!fromActive || !toActive) {
      return ExchangeRateValidationIssue.inactiveCurrency;
    }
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
