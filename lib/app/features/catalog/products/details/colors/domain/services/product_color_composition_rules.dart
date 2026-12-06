// lib/app/features/catalog/products/details/colors/domain/services/product_color_composition_rules.dart
//
// Pure percentage rules for composite product colors. No Flutter imports.
// Validation and name suggestion stay in ProductColorValidator and
// ProductColorNameSuggester; this file only keeps shares summing to 100.

class ProductColorPercentages {
  const ProductColorPercentages._();

  /// Equal shares for [count] colors that sum to exactly 100.
  /// The first color takes the rounding remainder.
  static List<int> equal(int count) {
    if (count <= 0) return const [];
    final base = 100 ~/ count;
    final result = List<int>.filled(count, base);
    result[0] += 100 - base * count;
    return result;
  }

  /// Sets [values] at [index] to [newValue] and rebalances the others
  /// proportionally so the total stays at 100. Every value is at least 1.
  ///
  /// The last other entry takes the remainder, so the sum is always exact.
  /// Returns a new list; [values] is not modified.
  static List<int> rebalance(List<int> values, int index, int newValue) {
    final n = values.length;
    if (n == 0) return const [];
    if (n == 1) return const [100];
    if (index < 0 || index >= n) return List<int>.from(values);

    final maxValue = 100 - (n - 1);
    final value = _clamp(newValue, 1, maxValue);
    final rem = 100 - value;

    final others = <int>[
      for (var i = 0; i < n; i++)
        if (i != index) i,
    ];
    final weights = [for (final v in values) v < 0 ? 0 : v];
    final oldTotal = others.fold<int>(0, (s, i) => s + weights[i]);

    final out = List<int>.from(values);
    out[index] = value;

    var left = rem;
    for (var k = 0; k < others.length; k++) {
      final i = others[k];
      final remainingAfter = others.length - k - 1;
      if (k == others.length - 1) {
        out[i] = left;
        break;
      }
      final ideal = oldTotal == 0
          ? (rem / others.length).round()
          : (rem * weights[i] / oldTotal).round();
      final p = _clamp(ideal, 1, left - remainingAfter);
      out[i] = p;
      left -= p;
    }
    return out;
  }

  static int _clamp(int v, int min, int max) {
    if (v < min) return min;
    if (v > max) return max;
    return v;
  }
}
