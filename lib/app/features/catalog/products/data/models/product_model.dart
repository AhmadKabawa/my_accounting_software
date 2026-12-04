import 'package:accounting_software/app/features/catalog/products/data/mappers/product_image_url_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

class ProductModel {
  const ProductModel({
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

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    final name = _string(json['name']);
    if (id == null) throw const FormatException('Invalid product id');
    if (name == null || name.trim().isEmpty) {
      throw const FormatException('Invalid product name');
    }

    final categories = _firstMap(json['product_categories']);
    final category = _firstMap(categories?['categories']);
    final variants = _firstMap(json['product_variants']);
    final colors = _firstMap(json['product_colors']);
    final image = _firstMap(json['product_images']);

    return ProductModel(
      id: id,
      name: name,
      modelCode: _string(json['model_code']),
      status: _status(_string(json['status'])),
      brandName: _string(_firstMap(json['brands'])?['name']),
      productTypeName: _string(_firstMap(json['product_types'])?['name']),
      primaryCategoryName: _string(category?['name']),
      variantCount: _integer(variants?['count']),
      colorCount: _integer(colors?['count']),
      createdAt: _dateTime(json['created_at']),
      updatedAt: _dateTime(json['updated_at']),
      primaryImageUrl: ProductImageUrlResolver.resolve(
        _string(image?['image_url']),
      ),
    );
  }

  static Map<String, dynamic>? _firstMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is List && value.isNotEmpty) {
      final first = value.first;
      if (first is Map<String, dynamic>) return first;
    }
    return null;
  }

  static String? _string(Object? value) => value is String ? value : null;

  static int? _integer(Object? value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');

  static DateTime? _dateTime(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  static ProductStatus _status(String? value) => switch (value) {
    'draft' => ProductStatus.draft,
    'published' => ProductStatus.published,
    'archived' => ProductStatus.archived,
    _ => throw FormatException('Unknown product status: $value'),
  };

  Product toEntity() => Product(
    id: id,
    name: name,
    modelCode: modelCode,
    status: status,
    brandName: brandName,
    productTypeName: productTypeName,
    primaryCategoryName: primaryCategoryName,
    variantCount: variantCount,
    colorCount: colorCount,
    createdAt: createdAt,
    updatedAt: updatedAt,
    primaryImageUrl: primaryImageUrl,
  );
}
