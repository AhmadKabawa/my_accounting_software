import 'package:equatable/equatable.dart';

class Brand extends Equatable {
  const Brand({
    required this.id,
    required this.name,
    required this.slug,
    this.logo,
    this.description,
    required this.isActive,
    this.productCount,
    this.discountTargetCount,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String slug;
  final String? logo;
  final String? description;
  final bool isActive;
  final int? productCount;

  /// Null until the backend exposes a verified polymorphic discount-target count.
  final int? discountTargetCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasProducts => productCount != null && productCount! > 0;
  bool get canDelete => productCount == 0 && discountTargetCount == 0;
  bool get productCountKnown => productCount != null;

  @override
  List<Object?> get props => [
    id,
    name,
    slug,
    logo,
    description,
    isActive,
    productCount,
    discountTargetCount,
    createdAt,
    updatedAt,
  ];
}
