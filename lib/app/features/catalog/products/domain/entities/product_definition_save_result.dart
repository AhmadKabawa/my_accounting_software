class ProductDefinitionSaveResult {
  const ProductDefinitionSaveResult({
    required this.productId,
    required this.updatedAt,
    required this.colorIdMap,
    required this.appliedSections,
  });

  final int productId;
  final DateTime updatedAt;
  final Map<String, int> colorIdMap;
  final List<String> appliedSections;
}
