import 'package:equatable/equatable.dart';

enum ProductStatus { draft, published, archived }

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.status,
    this.modelCode,
    this.brandName,
    this.productTypeName,
    this.primaryCategoryName,
    this.variantCount,
    this.primaryImageUrl,
  });
  final int id;
  final String name;
  final String? modelCode;
  final ProductStatus status;
  final String? brandName;
  final String? productTypeName;
  final String? primaryCategoryName;
  final int? variantCount;
  final String? primaryImageUrl;
  @override
  List<Object?> get props => [
    id,
    name,
    modelCode,
    status,
    brandName,
    productTypeName,
    primaryCategoryName,
    variantCount,
    primaryImageUrl,
  ];
}
