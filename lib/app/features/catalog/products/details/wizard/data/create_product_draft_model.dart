import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';

class CreateProductDraftModel {
  const CreateProductDraftModel({
    required this.productId,
    required this.slug,
    required this.updatedAt,
  });

  final int productId;
  final String slug;
  final DateTime updatedAt;

  factory CreateProductDraftModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['product_id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    final slug = json['slug'];
    final updatedAt = DateTime.tryParse(json['updated_at']?.toString() ?? '');
    if (id == null || id <= 0 || slug is! String || updatedAt == null) {
      throw const FormatException('Invalid product draft response');
    }
    return CreateProductDraftModel(
      productId: id,
      slug: slug,
      updatedAt: updatedAt,
    );
  }

  CreateProductDraftResult toEntity() => CreateProductDraftResult(
    productId: productId,
    slug: slug,
    updatedAt: updatedAt,
  );
}
