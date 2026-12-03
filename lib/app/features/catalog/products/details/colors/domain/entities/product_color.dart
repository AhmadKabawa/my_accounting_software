import 'package:equatable/equatable.dart';

class ProductColor extends Equatable {
  const ProductColor({
    this.id,
    this.tempId,
    required this.name,
    required this.sortOrder,
    required this.parts,
  });

  final int? id;
  final String? tempId;
  final String name;
  final int sortOrder;
  final List<ProductColorPart> parts;

  bool get isComposite => parts.length > 1 ||
      parts.any((part) => part.components.length > 1);

  @override
  List<Object?> get props => [id, tempId, name, sortOrder, parts];
}

class ProductColorPart extends Equatable {
  const ProductColorPart({this.partName, required this.components});

  final String? partName;
  final List<ProductColorComponent> components;

  @override
  List<Object?> get props => [partName, components];
}

class ProductColorComponent extends Equatable {
  const ProductColorComponent({
    required this.colorId,
    required this.colorName,
    required this.percentage,
    required this.isPrimary,
    required this.sortOrder,
    required this.isActive,
    this.hex,
    this.code,
    this.persistedColorId,
  });

  /// Reference color ID from public.colors, never product_color_id.
  final int colorId;
  final String colorName;
  final int percentage;
  final bool isPrimary;
  final int sortOrder;
  final bool isActive;
  final String? hex;
  final String? code;

  /// Previous reference ID, used to preserve historical inactive links.
  final int? persistedColorId;

  bool get preservesInactiveLink =>
      !isActive && persistedColorId == colorId;

  @override
  List<Object?> get props => [
    colorId,
    colorName,
    percentage,
    isPrimary,
    sortOrder,
    isActive,
    hex,
    code,
    persistedColorId,
  ];
}
