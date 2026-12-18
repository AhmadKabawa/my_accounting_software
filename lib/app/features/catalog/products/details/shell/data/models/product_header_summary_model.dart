import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';

class ProductHeaderSummaryModel {
  const ProductHeaderSummaryModel({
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
  final String status;
  final DateTime updatedAt;
  final String? modelCode;
  final String? brandName;
  final int variantCount;
  final String? primaryImagePath;
  final bool primaryImageIsPrimary;

  factory ProductHeaderSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    final name = _string(json['name']);
    final status = _string(json['status']);
    final updatedAt = DateTime.tryParse(_string(json['updated_at']) ?? '');
    if (id == null ||
        name == null ||
        name.trim().isEmpty ||
        status == null ||
        updatedAt == null) {
      throw const FormatException('Invalid product header summary');
    }

    final brand = _firstMap(json['brands']);
    final variants = _firstMap(json['product_variants']);
    return ProductHeaderSummaryModel(
      id: id,
      name: name,
      modelCode: _string(json['model_code']),
      status: status,
      brandName: _string(brand?['name']),
      variantCount: _integer(variants?['count']) ?? 0,
      primaryImagePath: _primaryImagePath(json['product_images']),
      primaryImageIsPrimary: _hasPrimaryImage(json['product_images']),
      updatedAt: updatedAt,
    );
  }

  static Map<String, dynamic>? _firstMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is List &&
        value.isNotEmpty &&
        value.first is Map<String, dynamic>) {
      return value.first as Map<String, dynamic>;
    }
    return null;
  }

  static String? _primaryImagePath(Object? value) {
    if (value is! Iterable<Object?>) return null;
    final rows =
        [
          for (final item in value)
            if (item is Map<String, dynamic>) Map<String, dynamic>.from(item),
        ]..sort((left, right) {
          final leftPrimary = left['is_primary'] == true;
          final rightPrimary = right['is_primary'] == true;
          if (leftPrimary != rightPrimary) return leftPrimary ? -1 : 1;
          return (_integer(left['sort_order']) ?? 0).compareTo(
            _integer(right['sort_order']) ?? 0,
          );
        });
    for (final row in rows) {
      final path = _string(row['image_url']);
      if (path != null && path.trim().isNotEmpty) return path;
    }
    return null;
  }

  static bool _hasPrimaryImage(Object? value) {
    if (value is! Iterable<Object?>) return false;
    return value.any(
      (item) =>
          item is Map<String, dynamic> &&
          item['is_primary'] == true &&
          (_string(item['image_url'])?.trim().isNotEmpty ?? false),
    );
  }

  static String? _string(Object? value) => value is String ? value : null;

  static int? _integer(Object? value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');

  ProductHeaderSummary toEntity() => ProductHeaderSummary(
    id: id,
    name: name,
    modelCode: modelCode,
    status: status,
    brandName: brandName,
    variantCount: variantCount,
    primaryImagePath: primaryImagePath,
    primaryImageIsPrimary: primaryImageIsPrimary,
    updatedAt: updatedAt,
  );
}
