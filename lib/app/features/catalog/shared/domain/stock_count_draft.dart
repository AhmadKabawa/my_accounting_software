import 'variant_scope.dart';

/// Local draft only. Empty input is deliberately distinct from an explicit zero.
class StockCountDraft {
  StockCountDraft(Iterable<ScopedVariant<int>> variants)
    : variants = List.unmodifiable(variants);
  final List<ScopedVariant<int>> variants;
  final Map<int, String> _counts = {};
  Map<int, String> get counts => Map.unmodifiable(_counts);
  static bool valid(String raw) =>
      RegExp(r'^\d+(?:\.\d+)?$').hasMatch(raw.trim());

  bool set(int variantId, String raw) {
    if (!variants.any((row) => row.id == variantId)) return false;
    final value = raw.trim();
    if (value.isEmpty) {
      _counts.remove(variantId);
      return true;
    }
    if (!valid(value)) return false;
    _counts[variantId] = value;
    return true;
  }

  bool apply(VariantScope<int> scope, String raw) {
    if (!valid(raw)) return false;
    final ids = VariantScopeResolver.resolve(scope, variants);
    if (ids.isEmpty) return false;
    for (final id in ids) {
      _counts[id] = raw.trim();
    }
    return true;
  }
}
