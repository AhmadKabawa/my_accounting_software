import 'package:accounting_software/app/core/foundation/validation/slug.dart';

class CreateProductDraftCommand {
  CreateProductDraftCommand({
    required Map<String, Object?> header,
    List<Map<String, Object?>> categories = const [],
    List<int> genderIds = const [],
  }) : header = Map<String, Object?>.unmodifiable(header),
       categories = List<Map<String, Object?>>.unmodifiable(
         categories.map(Map<String, Object?>.unmodifiable),
       ),
       genderIds = List<int>.unmodifiable(genderIds) {
    const allowed = {
      'name',
      'slug',
      'product_type_id',
      'brand_id',
      'origin_country_id',
      'authenticity_status',
      'description',
      'model_code',
      'generate_model_code',
    };
    final unknown = this.header.keys.toSet().difference(allowed);
    if (unknown.isNotEmpty || this.header.containsKey('status')) {
      throw ArgumentError('Invalid create_product_draft header keys');
    }
    final name = this.header['name'];
    final typeId = this.header['product_type_id'];
    if (name is! String ||
        name.trim().isEmpty ||
        name.trim().length > 250 ||
        typeId is! int ||
        typeId <= 0) {
      throw ArgumentError('Product name and product type are required');
    }
    final modelCode = this.header['model_code'];
    if (modelCode is String && modelCode.length > 100) {
      throw ArgumentError('Model code exceeds the database limit');
    }
    final slug = this.header['slug'];
    if (slug is! String || !Slug.isValid(slug)) {
      throw ArgumentError('A valid product slug is required');
    }
    if (this.genderIds.any((id) => id <= 0)) {
      throw ArgumentError('Gender identifiers must be positive');
    }
    if (this.categories.any(
      (item) =>
          item['category_id'] is! int ||
          (item['category_id'] as int) <= 0 ||
          item['is_primary'] is! bool,
    )) {
      throw ArgumentError('Invalid category payload');
    }
    if (this.categories.where((item) => item['is_primary'] == true).length >
        1) {
      throw ArgumentError('Only one primary category is allowed');
    }
    if (this.categories.any(
      (item) => item.keys.toSet().difference({
        'category_id',
        'is_primary',
      }).isNotEmpty,
    )) {
      throw ArgumentError('Invalid category payload');
    }
  }

  final Map<String, Object?> header;
  final List<Map<String, Object?>> categories;
  final List<int> genderIds;

  Map<String, Object?> toJson() => {
    'p_header': header,
    'p_categories': categories,
    'p_gender_ids': genderIds,
    'p_copy_size_groups': true,
    'p_copy_sizes': false,
  };
}
