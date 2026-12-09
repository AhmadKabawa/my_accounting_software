import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'variant_draft.dart';

enum VariantsLoadStatus { initial, loading, ready, error }

class VariantsSectionState extends Equatable {
  const VariantsSectionState({
    this.status = VariantsLoadStatus.initial,
    this.rows = const [],
    this.colors = const [],
    this.sizes = const [],
    this.modelCode = '',
    this.selectedColorKey,
    this.selectedSizeId,
    this.failure,
  });
  final VariantsLoadStatus status;
  final List<VariantDraft> rows;
  final List<VariantColorOption> colors;
  final List<VariantSizeOption> sizes;
  final String modelCode;
  final String? selectedColorKey;
  final int? selectedSizeId;
  final Failure? failure;

  @override
  List<Object?> get props => [status, rows, colors, sizes, modelCode, selectedColorKey, selectedSizeId, failure];

  VariantsSectionState copyWith({
    VariantsLoadStatus? status,
    List<VariantDraft>? rows,
    List<VariantColorOption>? colors,
    List<VariantSizeOption>? sizes,
    String? modelCode,
    String? selectedColorKey,
    bool clearSelectedColor = false,
    int? selectedSizeId,
    bool clearSelectedSize = false,
    Failure? failure,
    bool clearFailure = false,
  }) => VariantsSectionState(
    status: status ?? this.status,
    rows: rows ?? this.rows,
    colors: colors ?? this.colors,
    sizes: sizes ?? this.sizes,
    modelCode: modelCode ?? this.modelCode,
    selectedColorKey: clearSelectedColor ? null : selectedColorKey ?? this.selectedColorKey,
    selectedSizeId: clearSelectedSize ? null : selectedSizeId ?? this.selectedSizeId,
    failure: clearFailure ? null : failure ?? this.failure,
  );
}
