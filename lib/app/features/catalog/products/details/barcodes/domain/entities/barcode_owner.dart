class BarcodeOwner {
  const BarcodeOwner({
    required this.barcodeId,
    required this.variantId,
    required this.productId,
    required this.sku,
    required this.isActive,
  });

  final int barcodeId;
  final int variantId;
  final int productId;
  final String sku;
  final bool isActive;
}
