import 'package:equatable/equatable.dart';

enum FabricCategory {
  knit,
  woven,
  fleece;

  static FabricCategory? tryParse(Object? value) {
    for (final category in values) {
      if (category.name == value) return category;
    }
    return null;
  }
}

class CatalogFabricType extends Equatable {
  const CatalogFabricType({
    required this.id,
    required this.name,
    required this.code,
    this.fabricCategory,
    this.description,
    this.isNamedFabric = false,
    required this.isActive,
    this.productCount,
  });

  final int id;
  final String name;
  final String code;
  final FabricCategory? fabricCategory;
  final String? description;
  final bool isNamedFabric;
  final bool isActive;

  /// Null means usage could not be verified; deletion remains disabled.
  final int? productCount;
  bool get canDelete => productCount == 0;

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    fabricCategory,
    description,
    isNamedFabric,
    isActive,
    productCount,
  ];
}
