/// Immutable data required to render one variant label.
final class BarcodeLabel {
  const BarcodeLabel({
    required this.barcode,
    required this.barcodeType,
    required this.sku,
    this.productName,
    this.colorName,
    this.sizeName,
  });

  final String barcode;
  final String barcodeType;
  final String sku;
  final String? productName;
  final String? colorName;
  final String? sizeName;
}
