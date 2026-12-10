class ProductDefinitionSaveResult {
  const ProductDefinitionSaveResult({
    required this.productId,
    this.modelCode,
    required this.updatedAt,
    required this.colorIdMap,
    required this.variantIdMap,
    required this.barcodeIdMap,
    required this.generatedBarcodeMap,
    required this.productImageIdMap,
    required this.colorImageIdMap,
    required this.appliedSections,
    required this.storageCleanupPaths,
  });

  final int productId;
  final String? modelCode;
  final DateTime updatedAt;
  final Map<String, int> colorIdMap;
  final Map<String, int> variantIdMap;
  final Map<String, int> barcodeIdMap;
  final Map<String, String> generatedBarcodeMap;
  final Map<String, int> productImageIdMap;
  final Map<String, int> colorImageIdMap;
  final List<String> appliedSections;
  final List<String> storageCleanupPaths;
}
