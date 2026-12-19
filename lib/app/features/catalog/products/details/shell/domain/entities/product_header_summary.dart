import 'package:equatable/equatable.dart';

class ProductHeaderSummary extends Equatable {
  const ProductHeaderSummary({
    required this.id,
    required this.name,
    required this.status,
    required this.updatedAt,
    this.modelCode,
    this.brandName,
    this.variantCount = 0,
    this.primaryImagePath,
    this.primaryImageIsPrimary = false,
  });

  final int id;
  final String name;
  final String? modelCode;
  final String status;
  final String? brandName;
  final int variantCount;

  /// Storage path of the product's best available image, not a display URL.
  final String? primaryImagePath;
  final bool primaryImageIsPrimary;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    name,
    modelCode,
    status,
    brandName,
    variantCount,
    primaryImagePath,
    primaryImageIsPrimary,
    updatedAt,
  ];
}
