import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/entities/product_color.dart';
import '../../domain/repositories/product_color_repository.dart';

enum ProductColorsLoadStatus { initial, loading, content, empty, error }

class ProductColorsState extends Equatable {
  const ProductColorsState({
    this.status = ProductColorsLoadStatus.initial,
    this.colors = const [],
    this.references = const [],
    this.usedProductColorIds = const {},
    this.previewUsedColorIds = const {},
    this.previewUsedTempIds = const {},
    this.failure,
  });
  final ProductColorsLoadStatus status;
  final List<ProductColor> colors;
  final List<ProductColorReference> references;
  final Set<int> usedProductColorIds;
  final Set<int> previewUsedColorIds;
  final Set<String> previewUsedTempIds;
  final Failure? failure;

  ProductColorsState copyWith({
    ProductColorsLoadStatus? status,
    List<ProductColor>? colors,
    List<ProductColorReference>? references,
    Set<int>? usedProductColorIds,
    Set<int>? previewUsedColorIds,
    Set<String>? previewUsedTempIds,
    Failure? failure,
    bool clearFailure = false,
  }) => ProductColorsState(
    status: status ?? this.status,
    colors: colors ?? this.colors,
    references: references ?? this.references,
    usedProductColorIds: usedProductColorIds ?? this.usedProductColorIds,
    previewUsedColorIds: previewUsedColorIds ?? this.previewUsedColorIds,
    previewUsedTempIds: previewUsedTempIds ?? this.previewUsedTempIds,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [
    status,
    colors,
    references,
    usedProductColorIds,
    previewUsedColorIds,
    previewUsedTempIds,
    failure,
  ];
}
