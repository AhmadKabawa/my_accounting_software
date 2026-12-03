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
    };
    final unknown = this.header.keys.toSet().difference(allowed);
    if (unknown.isNotEmpty || this.header.containsKey('status')) {
      throw ArgumentError('Invalid create_product_draft header keys');
    }
    final name = this.header['name'];
    final typeId = this.header['product_type_id'];
    if (name is! String || name.trim().isEmpty || typeId is! int || typeId <= 0) {
      throw ArgumentError('Product name and product type are required');
    }
    if (this.categories.where((item) => item['is_primary'] == true).length > 1) {
      throw ArgumentError('Only one primary category is allowed');
    }
    if (this.categories.any((item) => item.keys.toSet().difference({'category_id', 'is_primary'}).isNotEmpty)) {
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
