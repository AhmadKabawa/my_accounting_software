import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductDefinitionSaveResultModel {
  const ProductDefinitionSaveResultModel({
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

  factory ProductDefinitionSaveResultModel.fromJson(Map<String, dynamic> json) {
    final rawProductId = json['product_id'];
    final productId = rawProductId is int
        ? rawProductId
        : int.tryParse(rawProductId?.toString() ?? '');
    final rawModelCode = json['model_code'];
    if (rawModelCode != null && rawModelCode is! String) {
      throw const FormatException('Invalid model_code');
    }
    final rawUpdatedAt = json['updated_at'];
    final updatedAt = rawUpdatedAt is String
        ? DateTime.tryParse(rawUpdatedAt)
        : null;
    if (productId == null || productId <= 0 || updatedAt == null) {
      throw const FormatException(
        'Invalid save_product_definition_full response',
      );
    }

    final rawApplied = json['applied'];
    if (rawApplied is! List) {
      throw const FormatException('Invalid applied sections');
    }
    final appliedSections = <String>[];
    for (final value in rawApplied) {
      if (value is! String || value.isEmpty) {
        throw const FormatException('Invalid applied section value');
      }
      appliedSections.add(value);
    }

    final rawCleanupPaths = json['storage_cleanup_paths'];
    if (rawCleanupPaths is! List) {
      throw const FormatException('Invalid storage_cleanup_paths');
    }
    final storageCleanupPaths = <String>[];
    for (final value in rawCleanupPaths) {
      if (value is! String || value.isEmpty) {
        throw const FormatException('Invalid storage cleanup path');
      }
      storageCleanupPaths.add(value);
    }

    return ProductDefinitionSaveResultModel(
      productId: productId,
      modelCode: rawModelCode as String?,
      updatedAt: updatedAt,
      colorIdMap: _readIdMap(json, 'color_id_map'),
      variantIdMap: _readIdMap(json, 'variant_id_map'),
      barcodeIdMap: _readIdMap(json, 'barcode_id_map'),
      generatedBarcodeMap: _readStringMap(json, 'generated_barcode_map'),
      productImageIdMap: _readIdMap(json, 'product_image_id_map'),
      colorImageIdMap: _readIdMap(json, 'color_image_id_map'),
      appliedSections: List.unmodifiable(appliedSections),
      storageCleanupPaths: List.unmodifiable(storageCleanupPaths),
    );
  }

  static Map<String, int> _readIdMap(Map<String, dynamic> json, String key) {
    final raw = json[key];
    if (raw == null) {
      return const {};
    }
    if (raw is! Map) {
      throw FormatException('Invalid $key');
    }

    final result = <String, int>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      final id = value is int ? value : int.tryParse(value.toString());
      if (id == null || id <= 0) {
        throw FormatException('Invalid $key value');
      }
      result[entry.key.toString()] = id;
    }
    return Map.unmodifiable(result);
  }

  static Map<String, String> _readStringMap(
    Map<String, dynamic> json,
    String key,
  ) {
    final raw = json[key];
    if (raw == null) {
      return const {};
    }
    if (raw is! Map) {
      throw FormatException('Invalid $key');
    }

    final result = <String, String>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is! String || value.isEmpty) {
        throw FormatException('Invalid $key value');
      }
      result[entry.key.toString()] = value;
    }
    return Map.unmodifiable(result);
  }

  ProductDefinitionSaveResult toEntity() => ProductDefinitionSaveResult(
    productId: productId,
    modelCode: modelCode,
    updatedAt: updatedAt,
    colorIdMap: colorIdMap,
    variantIdMap: variantIdMap,
    barcodeIdMap: barcodeIdMap,
    generatedBarcodeMap: generatedBarcodeMap,
    productImageIdMap: productImageIdMap,
    colorImageIdMap: colorImageIdMap,
    appliedSections: appliedSections,
    storageCleanupPaths: storageCleanupPaths,
  );
}
