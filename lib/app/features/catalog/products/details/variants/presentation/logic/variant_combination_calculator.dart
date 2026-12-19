import '../cubit/variant_draft.dart';

/// Describes one color/size pair that can be created or reactivated.
class VariantCombinationCandidate {
  const VariantCombinationCandidate({
    required this.color,
    required this.size,
    required this.existing,
  });

  final VariantColorOption? color;
  final VariantSizeOption? size;
  final VariantDraft? existing;

  bool get isReactivation =>
      existing?.isPersisted == true && !existing!.isActive;
  bool get isPreservedDraft => existing != null && !existing!.isPersisted;
  bool get isMissing => existing == null;
}

/// Pure result for the new-combinations strip.
///
/// Active existing pairs are excluded. Inactive saved pairs are retained as
/// reactivation candidates so generation never attempts to insert duplicates.
class VariantCombinationSummary {
  const VariantCombinationSummary({
    required this.candidates,
    required this.missingCount,
    required this.reactivationCount,
    required this.limit,
  });

  final List<VariantCombinationCandidate> candidates;
  final int missingCount;
  final int reactivationCount;
  final int limit;

  int get totalToGenerate => missingCount + reactivationCount;
  bool get exceedsLimit => totalToGenerate > limit;
}

abstract final class VariantCombinationCalculator {
  static const defaultLimit = 200;

  static VariantCombinationSummary calculate({
    required List<VariantColorOption> colors,
    required List<VariantSizeOption> sizes,
    required List<VariantDraft> rows,
    int limit = defaultLimit,
  }) {
    if (limit < 0) {
      throw ArgumentError.value(limit, 'limit', 'Must not be negative.');
    }

    if (colors.isEmpty || sizes.isEmpty) {
      return VariantCombinationSummary(
        candidates: const [],
        missingCount: 0,
        reactivationCount: 0,
        limit: limit,
      );
    }

    final selectedColors = colors;
    final selectedSizes = sizes;

    final existingByPair = <String, VariantDraft>{};
    for (final row in rows) {
      final colorKey = _rowColorKey(row);
      final pairKey = _pairKey(colorKey, row.sizeId);
      final current = existingByPair[pairKey];
      if (current == null || (!current.isActive && row.isActive)) {
        existingByPair[pairKey] = row;
      }
    }

    final candidates = <VariantCombinationCandidate>[];
    var missingCount = 0;
    var reactivationCount = 0;

    for (final color in selectedColors) {
      for (final size in selectedSizes) {
        final colorKey = color.id != null
            ? 'id:${color.id}'
            : color.tempId != null
            ? 'draft:${color.tempId}'
            : 'key:${color.key}';
        final key = _pairKey(colorKey, size.id);
        final existing = existingByPair[key];
        if (existing != null && existing.isActive && existing.isPersisted)
          continue;

        candidates.add(
          VariantCombinationCandidate(
            color: color,
            size: size,
            existing: existing,
          ),
        );
        if (existing == null) {
          missingCount++;
        } else if (existing.isPersisted) {
          reactivationCount++;
        }
      }
    }

    return VariantCombinationSummary(
      candidates: List.unmodifiable(candidates),
      missingCount: missingCount,
      reactivationCount: reactivationCount,
      limit: limit,
    );
  }

  static String _rowColorKey(VariantDraft row) {
    if (row.productColorId != null) return 'id:${row.productColorId}';
    if (row.productColorTempId != null)
      return 'draft:${row.productColorTempId}';
    return 'none';
  }

  static String _pairKey(String colorKey, int? sizeId) =>
      '$colorKey:${sizeId ?? 'none'}';
}
