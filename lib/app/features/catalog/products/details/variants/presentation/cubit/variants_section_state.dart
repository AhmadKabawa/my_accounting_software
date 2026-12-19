import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/variant_unit_record.dart';
import 'variant_draft.dart';

enum VariantsLoadStatus { initial, loading, ready, error }

class VariantsSectionState extends Equatable {
  const VariantsSectionState({
    this.status = VariantsLoadStatus.initial,
    this.rows = const [],
    this.colors = const [],
    this.sizes = const [],
    this.units = const [],
    this.modelCode = '',
    this.requiresVariantOptionValues = false,
    this.selectedColorKey,
    this.selectedSizeId,
    this.selectedUnitId,
    this.failure,
  });
  final VariantsLoadStatus status;
  final List<VariantDraft> rows;
  final List<VariantColorOption> colors;
  final List<VariantSizeOption> sizes;
  final List<VariantUnitRecord> units;
  final String modelCode;
  final bool requiresVariantOptionValues;
  final String? selectedColorKey;
  final int? selectedSizeId;
  final int? selectedUnitId;
  final Failure? failure;

  @override
  List<Object?> get props => [
    status,
    rows,
    colors,
    sizes,
    units,
    modelCode,
    selectedColorKey,
    selectedSizeId,
    selectedUnitId,
    requiresVariantOptionValues,
    failure,
  ];

  VariantsSectionState copyWith({
    VariantsLoadStatus? status,
    List<VariantDraft>? rows,
    List<VariantColorOption>? colors,
    List<VariantSizeOption>? sizes,
    List<VariantUnitRecord>? units,
    String? modelCode,
    bool? requiresVariantOptionValues,
    String? selectedColorKey,
    bool clearSelectedColor = false,
    int? selectedSizeId,
    bool clearSelectedSize = false,
    int? selectedUnitId,
    bool clearSelectedUnit = false,
    Failure? failure,
    bool clearFailure = false,
  }) => VariantsSectionState(
    status: status ?? this.status,
    rows: rows ?? this.rows,
    colors: colors ?? this.colors,
    sizes: sizes ?? this.sizes,
    units: units ?? this.units,
    modelCode: modelCode ?? this.modelCode,
    requiresVariantOptionValues:
        requiresVariantOptionValues ?? this.requiresVariantOptionValues,
    selectedColorKey: clearSelectedColor
        ? null
        : selectedColorKey ?? this.selectedColorKey,
    selectedSizeId: clearSelectedSize
        ? null
        : selectedSizeId ?? this.selectedSizeId,
    selectedUnitId: clearSelectedUnit
        ? null
        : selectedUnitId ?? this.selectedUnitId,
    failure: clearFailure ? null : failure ?? this.failure,
  );
}
