/// Complete desired state for the loaded CAT-02 sections.
///
/// The backend RPC treats B-42 sections as complete desired state. B-57
/// variants/barcodes are upsert lists; image deletion requires an explicit
/// delete item. Omitted top-level sections are left untouched.
class ProductDefinitionSaveCommand {
  ProductDefinitionSaveCommand({
    required this.productId,
    required this.expectedUpdatedAt,
    required Map<String, Object?> payload,
  }) : payload = Map<String, Object?>.unmodifiable(payload) {
    if (productId <= 0) {
      throw ArgumentError.value(productId, 'productId', 'Must be positive');
    }
    const allowedSections = <String>{
      'header',
      'categories',
      'genders',
      'size_groups',
      'sizes',
      'colors',
      'descriptive',
      'attributes',
      'option_values',
      'variants',
      'barcodes',
      'product_images',
      'color_images',
    };
    final unknown = this.payload.keys.toSet().difference(allowedSections);
    if (unknown.isNotEmpty) {
      throw ArgumentError.value(
        unknown,
        'payload',
        'Contains sections not supported by save_product_definition_full',
      );
    }
    final header = this.payload['header'];
    if (header != null) {
      if (header is! Map<String, Object?>) {
        throw ArgumentError.value(
          header,
          'payload.header',
          'Must be an object',
        );
      }
      if (header.containsKey('status') || header.containsKey('variant_key')) {
        throw ArgumentError(
          'header.status and header.variant_key are backend-managed fields',
        );
      }
    }
  }

  final int productId;
  final DateTime expectedUpdatedAt;
  final Map<String, Object?> payload;
}
