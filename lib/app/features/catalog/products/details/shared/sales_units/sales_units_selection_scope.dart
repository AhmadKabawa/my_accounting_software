import 'sales_units_row_key.dart';

enum SalesUnitsSelectionKind {
  all,
  sameColor,
  sameSize,
  sameColorAndSize,
  mixed,
}

enum SalesUnitsHomogeneousField { color, size, unit }

class SalesUnitsSelectionRow {
  const SalesUnitsSelectionRow({
    required this.key,
    this.colorKey,
    this.sizeId,
    this.unitId,
  });

  final SalesUnitsRowKey key;
  final String? colorKey;
  final int? sizeId;
  final int? unitId;
}

/// A typed description of the current selection, including draft rows.
class SalesUnitsSelectionScope {
  const SalesUnitsSelectionScope({
    required this.kind,
    required this.homogeneousFields,
    required this.selectedCount,
    required this.totalCount,
  });

  const SalesUnitsSelectionScope.empty()
      : kind = SalesUnitsSelectionKind.mixed,
        homogeneousFields = const {},
        selectedCount = 0,
        totalCount = 0;

  final SalesUnitsSelectionKind kind;
  final Set<SalesUnitsHomogeneousField> homogeneousFields;
  final int selectedCount;
  final int totalCount;

  bool get isEmpty => selectedCount == 0;
  bool get coversAllRows => selectedCount > 0 && selectedCount == totalCount;
  bool get hasHomogeneousColor =>
      homogeneousFields.contains(SalesUnitsHomogeneousField.color);
  bool get hasHomogeneousSize =>
      homogeneousFields.contains(SalesUnitsHomogeneousField.size);
  bool get hasHomogeneousUnit =>
      homogeneousFields.contains(SalesUnitsHomogeneousField.unit);

  factory SalesUnitsSelectionScope.fromRows({
    required List<SalesUnitsSelectionRow> selected,
    required int totalCount,
  }) {
    if (selected.isEmpty) return const SalesUnitsSelectionScope.empty();

    final first = selected.first;
    final sameColor = selected.every((row) => row.colorKey == first.colorKey);
    final sameSize = selected.every((row) => row.sizeId == first.sizeId);
    final sameUnit = selected.every((row) => row.unitId == first.unitId);
    final fields = <SalesUnitsHomogeneousField>{
      if (sameColor) SalesUnitsHomogeneousField.color,
      if (sameSize) SalesUnitsHomogeneousField.size,
      if (sameUnit) SalesUnitsHomogeneousField.unit,
    };
    final isAll = totalCount > 0 && selected.length == totalCount;
    final kind = isAll
        ? SalesUnitsSelectionKind.all
        : sameColor && sameSize
            ? SalesUnitsSelectionKind.sameColorAndSize
            : sameColor
                ? SalesUnitsSelectionKind.sameColor
                : sameSize
                    ? SalesUnitsSelectionKind.sameSize
                    : SalesUnitsSelectionKind.mixed;
    return SalesUnitsSelectionScope(
      kind: kind,
      homogeneousFields: Set.unmodifiable(fields),
      selectedCount: selected.length,
      totalCount: totalCount,
    );
  }
}
