import 'package:equatable/equatable.dart';

enum MaterialType {
  natural,
  synthetic,
  blended;

  static MaterialType? tryParse(Object? value) {
    for (final type in values) {
      if (type.name == value) return type;
    }
    return null;
  }
}

class CatalogMaterial extends Equatable {
  const CatalogMaterial({
    required this.id,
    required this.name,
    required this.code,
    this.materialType,
    this.description,
    required this.isActive,
    this.productCount,
  });
  final int id;
  final String name;
  final String code;
  final MaterialType? materialType;
  final String? description;
  final bool isActive;

  /// Null means the relationship count could not be verified.
  final int? productCount;
  bool get canDelete => productCount == 0;
  @override
  List<Object?> get props => [
    id,
    name,
    code,
    materialType,
    description,
    isActive,
    productCount,
  ];
}
