class ProductBarcodeVariant {
  const ProductBarcodeVariant({
    required this.id,
    this.tempId,
    required this.sku,
    this.productColorId,
    this.colorName,
    this.sizeId,
    this.sizeName,
    this.isActive = true,
  });

  final int id;
  final String? tempId;
  String get variantRef => tempId == null ? 'id:$id' : 'temp:$tempId';
  final String sku;
  final bool isActive;
  final int? productColorId;
  final String? colorName;
  final int? sizeId;
  final String? sizeName;
}

class ProductBarcodeEntry {
  const ProductBarcodeEntry({
    this.id,
    this.tempId,
    required this.variantId,
    this.variantTempId,
    required this.barcode,
    required this.barcodeType,
    required this.source,
    required this.isPrimary,
    required this.isActive,
    this.generateInternal = false,
  });

  factory ProductBarcodeEntry.internalGeneration({
    required String tempId,
    required int variantId,
    String? variantTempId,
    required bool isPrimary,
  }) => ProductBarcodeEntry(
    tempId: tempId,
    variantId: variantId,
    variantTempId: variantTempId,
    barcode: '',
    barcodeType: 'EAN13',
    source: 'internal',
    isPrimary: isPrimary,
    isActive: true,
    generateInternal: true,
  );

  final int? id;
  final String? tempId;
  final int variantId;
  final String? variantTempId;
  String get variantRef =>
      variantTempId == null ? 'id:$variantId' : 'temp:$variantTempId';
  final String barcode;
  final String barcodeType;
  final String source;
  final bool isPrimary;
  final bool isActive;
  final bool generateInternal;
  String get key => id != null ? 'id:$id' : 'temp:$tempId';

  ProductBarcodeEntry copyWith({
    int? id,
    String? barcode,
    String? barcodeType,
    String? source,
    bool? isPrimary,
    bool? isActive,
    bool? generateInternal,
  }) => ProductBarcodeEntry(
    id: id ?? this.id,
    tempId: tempId,
    variantId: variantId,
    variantTempId: variantTempId,
    barcode: barcode ?? this.barcode,
    barcodeType: barcodeType ?? this.barcodeType,
    source: source ?? this.source,
    isPrimary: isPrimary ?? this.isPrimary,
    isActive: isActive ?? this.isActive,
    generateInternal: generateInternal ?? this.generateInternal,
  );

  Map<String, Object?> toPayload() => {
    if (id != null) 'id': id,
    if (tempId != null) 'temp_id': tempId,
    if (variantTempId != null)
      'variant_temp_id': variantTempId
    else
      'variant_id': variantId,
    if (generateInternal)
      'generate_internal': true
    else
      'barcode': barcode.trim(),
    'barcode_type': barcodeType,
    'source': source,
    'is_primary': isPrimary,
    'is_active': isActive,
  };
}

class ProductBarcodesData {
  const ProductBarcodesData({required this.variants, required this.entries});

  final List<ProductBarcodeVariant> variants;
  final List<ProductBarcodeEntry> entries;
}
