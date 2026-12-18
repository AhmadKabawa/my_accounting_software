enum PriceCardSelectionMode { all, color, size, manual, scan }

enum PriceCardExclusionReason { missingPrice, missingExchangeRate }

final class PriceCardSelection {
  const PriceCardSelection._();

  static List<T> filter<T>({
    required Iterable<T> variants,
    required PriceCardSelectionMode mode,
    required bool Function(T) isActive,
    required int Function(T) idOf,
    required String? Function(T) colorOf,
    required String? Function(T) sizeOf,
    String? color,
    String? size,
    Set<int> manualIds = const <int>{},
    Set<int> scannedIds = const <int>{},
  }) {
    final active = variants.where(isActive);
    return switch (mode) {
      PriceCardSelectionMode.all => active.toList(),
      PriceCardSelectionMode.color =>
        color == null
            ? <T>[]
            : active.where((variant) => colorOf(variant) == color).toList(),
      PriceCardSelectionMode.size =>
        size == null
            ? <T>[]
            : active.where((variant) => sizeOf(variant) == size).toList(),
      PriceCardSelectionMode.manual =>
        active.where((variant) => manualIds.contains(idOf(variant))).toList(),
      PriceCardSelectionMode.scan =>
        active.where((variant) => scannedIds.contains(idOf(variant))).toList(),
    };
  }
}

PriceCardExclusionReason? priceCardExclusionReason({
  required bool hasPrice,
  required bool hasApprovedExchangeRate,
}) {
  if (!hasApprovedExchangeRate) {
    return PriceCardExclusionReason.missingExchangeRate;
  }
  if (!hasPrice) return PriceCardExclusionReason.missingPrice;
  return null;
}
