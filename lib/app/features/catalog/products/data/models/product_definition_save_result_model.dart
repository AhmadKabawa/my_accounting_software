import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductDefinitionSaveResultModel {
  const ProductDefinitionSaveResultModel({
    required this.productId,
    required this.updatedAt,
    required this.colorIdMap,
    required this.appliedSections,
  });

  final int productId;
  final DateTime updatedAt;
  final Map<String, int> colorIdMap;
  final List<String> appliedSections;

  factory ProductDefinitionSaveResultModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawProductId = json['product_id'];
    final productId = rawProductId is int
        ? rawProductId
        : int.tryParse(rawProductId?.toString() ?? '');
    final rawUpdatedAt = json['updated_at'];
    final updatedAt = rawUpdatedAt is String
        ? DateTime.tryParse(rawUpdatedAt)
        : null;
    if (productId == null || productId <= 0 || updatedAt == null) {
      throw const FormatException(
        'Invalid save_product_definition response',
      );
    }

    final rawColorMap = json['color_id_map'];
    final colorIdMap = <String, int>{};
    if (rawColorMap is Map) {
      for (final entry in rawColorMap.entries) {
        final value = entry.value;
        final id = value is int ? value : int.tryParse(value.toString());
        if (id == null) {
          throw const FormatException('Invalid color_id_map value');
        }
        colorIdMap[entry.key.toString()] = id;
      }
    }

    final rawApplied = json['applied'];
    final applied = rawApplied is List
        ? rawApplied.whereType<String>().toList(growable: false)
        : const <String>[];

    return ProductDefinitionSaveResultModel(
      productId: productId,
      updatedAt: updatedAt,
      colorIdMap: Map.unmodifiable(colorIdMap),
      appliedSections: applied,
    );
  }

  ProductDefinitionSaveResult toEntity() => ProductDefinitionSaveResult(
    productId: productId,
    updatedAt: updatedAt,
    colorIdMap: colorIdMap,
    appliedSections: appliedSections,
  );
}
