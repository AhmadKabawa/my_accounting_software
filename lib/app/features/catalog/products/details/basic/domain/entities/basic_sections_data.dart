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
}
