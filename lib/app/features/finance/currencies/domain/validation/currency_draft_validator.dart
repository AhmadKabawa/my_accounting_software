import 'package:decimal/decimal.dart';

enum CurrencyValidationIssue {
  invalidCodeCase,
  invalidDecimalPlaces,
  invalidRoundingIncrement,
}

abstract final class CurrencyDraftValidator {
  static CurrencyValidationIssue? codeCase(String? raw) =>
      raw != raw?.toUpperCase()
      ? CurrencyValidationIssue.invalidCodeCase
      : null;
  static CurrencyValidationIssue? decimalPlaces(String? raw) {
    final n = int.tryParse(raw ?? '');
    return n == null || n < 0 || n > 8
        ? CurrencyValidationIssue.invalidDecimalPlaces
        : null;
  }

  static CurrencyValidationIssue? roundingIncrement(String? raw) {
    final s = (raw ?? '').trim();
    try {
      final d = Decimal.parse(s);
      final p = s.split('.');
      if (d.sign < 0 ||
          (p.length > 1 && p.last.length > 6) ||
          p.first.replaceFirst('-', '').length > 14)
        return CurrencyValidationIssue.invalidRoundingIncrement;
      return null;
    } catch (_) {
      return CurrencyValidationIssue.invalidRoundingIncrement;
    }
  }
}
