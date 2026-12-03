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
  });

  final int id;
  final String name;
  final String? modelCode;
  final String status;
  final String? brandName;
  final int variantCount;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    name,
    modelCode,
    status,
    brandName,
    variantCount,
    updatedAt,
  ];
}
