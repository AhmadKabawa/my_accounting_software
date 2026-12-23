import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';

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
    this.colorCount,
    this.createdAt,
    this.updatedAt,
    this.primaryImageUrl,
    this.rollups = const [],
    this.rollupsUnavailable = false,
  });
  final int id;
  final String name;
  final String? modelCode;
  final ProductStatus status;
  final String? brandName;
  final String? productTypeName;
  final String? primaryCategoryName;
  final int? variantCount;
  final int? colorCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? primaryImageUrl;
  final List<ProductRollup> rollups;
  final bool rollupsUnavailable;
  Product withRollups(List<ProductRollup> values, {bool unavailable = false}) =>
      Product(
        id: id,
        name: name,
        status: status,
        modelCode: modelCode,
        brandName: brandName,
        productTypeName: productTypeName,
        primaryCategoryName: primaryCategoryName,
        variantCount: variantCount,
        colorCount: colorCount,
        createdAt: createdAt,
        updatedAt: updatedAt,
        primaryImageUrl: primaryImageUrl,
        rollups: List.unmodifiable(values),
        rollupsUnavailable: unavailable,
      );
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
    colorCount,
    createdAt,
    updatedAt,
    primaryImageUrl,
    rollups,
    rollupsUnavailable,
  ];
}
