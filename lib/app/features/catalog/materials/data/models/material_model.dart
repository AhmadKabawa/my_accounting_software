import 'package:accounting_software/app/features/catalog/materials/domain/entity/material.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/data/embedded_count.dart';

class MaterialModel {
  const MaterialModel({
    required this.id,
    required this.name,
    required this.code,
    required this.isActive,
    this.materialType,
    this.description,
    this.productCount,
  });
  final int id;
  final String name;
  final String code;
  final bool isActive;
  final MaterialType? materialType;
  final String? description;
  final int? productCount;
  factory MaterialModel.fromJson(Map<String, dynamic> json) {
    final raw = json['id'];
    final id = raw is int ? raw : int.tryParse(raw.toString());
    if (id == null) throw const FormatException('Invalid material id');
    return MaterialModel(
      id: id,
      name: _requiredString(json, 'name'),
      code: _requiredString(json, 'code'),
      isActive: _boolean(json['is_active'], fallback: true),
      materialType: MaterialType.tryParse(json['material_type']),
      description: _optionalString(json['description']),
      productCount: readEmbeddedCount(json['product_materials']),
    );
  }
  CatalogMaterial toEntity() => CatalogMaterial(
    id: id,
    name: name,
    code: code,
    isActive: isActive,
    materialType: materialType,
    description: description,
    productCount: productCount,
  );
  Map<String, Object?> toJson() => {
    'name': name,
    'code': code,
    'material_type': materialType?.name,
    'description': description,
    'is_active': isActive,
  };
  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw FormatException('Invalid $key');
  }

  static String? _optionalString(Object? value) =>
      value is String ? value : null;
  static bool _boolean(Object? value, {required bool fallback}) =>
      value is bool ? value : fallback;
}
