import 'package:equatable/equatable.dart';

class VariantColorRecord extends Equatable {
  const VariantColorRecord({
    required this.id,
    required this.name,
    this.skuCode,
  });
  final int id;
  final String name;
  final String? skuCode;
  @override
  List<Object?> get props => [id, name, skuCode];
}

class VariantSizeRecord extends Equatable {
  const VariantSizeRecord({
    required this.id,
    required this.name,
    this.code,
    this.sortOrder = 0,
  });
  final int id;
  final String name;
  final String? code;
  final int sortOrder;
  @override
  List<Object?> get props => [id, name, code, sortOrder];
}

class VariantOptionsRecord extends Equatable {
  VariantOptionsRecord({
    this.modelCode = '',
    this.productTypeId,
    this.requiresVariantOptionValues = false,
    required List<VariantColorRecord> colors,
    required List<VariantSizeRecord> sizes,
  }) : colors = List.unmodifiable(colors),
       sizes = List.unmodifiable(sizes);
  final String modelCode;
  final int? productTypeId;
  final bool requiresVariantOptionValues;
  final List<VariantColorRecord> colors;
  final List<VariantSizeRecord> sizes;
  @override
  List<Object?> get props => [
    modelCode,
    productTypeId,
    requiresVariantOptionValues,
    colors,
    sizes,
  ];
}
