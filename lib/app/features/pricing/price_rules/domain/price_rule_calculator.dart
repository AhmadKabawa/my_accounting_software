class PriceRuleCalculator {
  const PriceRuleCalculator._();

  static double? calculate({
    required double cost,
    required double percentage,
    required String method,
  }) {
    if (cost < 0 || percentage < 0) return null;
    if (method == 'markup') return cost * (1 + percentage / 100);
    if (method == 'margin' && percentage < 100) return cost / (1 - percentage / 100);
    return null;
  }
}
