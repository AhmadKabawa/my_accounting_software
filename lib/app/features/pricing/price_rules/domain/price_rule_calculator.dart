import 'dart:math' as math;

class PriceRuleCalculator {
  const PriceRuleCalculator._();

  static double? calculate({
    required double cost,
    required double percentage,
    required String method,
    double? roundingIncrement,
    int? decimalPlaces,
  }) {
    if (cost < 0 || percentage < 0) return null;
    double? value;
    if (method == 'markup') value = cost * (1 + percentage / 100);
    if (method == 'margin' && percentage < 100) value = cost / (1 - percentage / 100);
    if (value == null) return null;
    if (roundingIncrement != null && roundingIncrement > 0) {
      value = (value / roundingIncrement).round() * roundingIncrement;
    }
    if (decimalPlaces != null && decimalPlaces >= 0 && decimalPlaces <= 8) {
      final scale = math.pow(10, decimalPlaces).toDouble();
      value = (value * scale).round() / scale;
    }
    return value;
  }
}
