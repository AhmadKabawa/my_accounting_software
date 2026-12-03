class CreateProductDraftResult {
  const CreateProductDraftResult({
    required this.productId,
    required this.slug,
    required this.updatedAt,
  });

  final int productId;
  final String slug;
  final DateTime updatedAt;
}
