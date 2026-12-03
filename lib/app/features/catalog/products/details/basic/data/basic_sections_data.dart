import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class BasicSectionsData {
  const BasicSectionsData({
    required this.id,
    required this.name,
    required this.slug,
    required this.modelCode,
    required this.description,
    required this.authenticityStatus,
    required this.productTypeId,
    required this.productTypeName,
    required this.brandId,
    required this.brandName,
    required this.brandSlug,
    required this.originCountryId,
    required this.originCountryName,
    required this.categories,
    required this.genders,
    required this.primaryCategoryId,
    required this.variantCount,
    required this.attributeValueCount,
    required this.optionValueCount,
  });

  final int id;
  final String name;
  final String slug;
  final String modelCode;
  final String description;
  final String authenticityStatus;
  final int productTypeId;
  final String? productTypeName;
  final int? brandId;
  final String? brandName;
  final String? brandSlug;
  final int? originCountryId;
  final String? originCountryName;
  final List<CatalogLookup> categories;
  final List<CatalogLookup> genders;
  final int? primaryCategoryId;
  final int variantCount;
  final int attributeValueCount;
  final int optionValueCount;

  bool get isProductTypeLocked =>
      variantCount > 0 || attributeValueCount > 0 || optionValueCount > 0;

  factory BasicSectionsData.fromJson(Map<String, dynamic> json) {
    final type = _relation(json['product_types']);
    final brand = _relation(json['brands']);
    final country = _relation(json['countries']);
    final categoryRows = _rows(json['product_categories']);
    final genderRows = _rows(json['product_genders']);
    final categories = <CatalogLookup>[];
    int? primary;
    for (final row in categoryRows) {
      final category = _relation(row['categories']);
      final id = _int(row['category_id']) ?? _int(category['id']);
      final name = _string(category['name']);
      if (id == null || name == null) continue;
      categories.add(
        CatalogLookup(
          id: id,
          name: name,
          parentId: _int(category['parent_id']),
        ),
      );
      if (row['is_primary'] == true) primary = id;
    }
    final genders = <CatalogLookup>[];
    for (final row in genderRows) {
      final gender = _relation(row['genders']);
      final id = _int(row['gender_id']) ?? _int(gender['id']);
      final name = _string(gender['name']);
      if (id != null && name != null) {
        genders.add(CatalogLookup(id: id, name: name));
      }
    }
    return BasicSectionsData(
      id: _int(json['id']) ?? 0,
      name: _string(json['name']) ?? '',
      slug: _string(json['slug']) ?? '',
      modelCode: _string(json['model_code']) ?? '',
      description: _string(json['description']) ?? '',
      authenticityStatus: _string(json['authenticity_status']) ?? 'unknown',
      productTypeId: _int(json['product_type_id']) ?? 0,
      productTypeName: _string(type['name']),
      brandId: _int(json['brand_id']),
      brandName: _string(brand['name']),
      brandSlug: _string(brand['slug']),
      originCountryId: _int(json['origin_country_id']),
      originCountryName: _string(country['name']),
      categories: List.unmodifiable(categories),
      genders: List.unmodifiable(genders),
      primaryCategoryId: primary,
      variantCount: _count(json['product_variants']),
      attributeValueCount: _count(json['product_attribute_values']),
      optionValueCount: _count(json['product_option_values']),
    );
  }
}

Map<String, dynamic> _relation(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is List && value.isNotEmpty && value.first is Map<String, dynamic>) {
    return value.first as Map<String, dynamic>;
  }
  return const {};
}

List<Map<String, dynamic>> _rows(Object? value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList(growable: false);
}

int _count(Object? value) {
  final row = _relation(value);
  return _int(row['count']) ?? 0;
}

int? _int(Object? value) =>
    value is int ? value : int.tryParse(value?.toString() ?? '');

String? _string(Object? value) => value is String ? value : null;
