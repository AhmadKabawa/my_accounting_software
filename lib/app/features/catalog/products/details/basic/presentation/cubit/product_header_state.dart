import 'package:accounting_software/app/core/error/failures/failure.dart';

class ProductHeaderState {
  const ProductHeaderState({
    this.loading = true,
    this.failure,
    this.name = '',
    this.slug = '',
    this.modelCode = '',
    this.modelCodeGenerated = false,
    this.generatingModelCode = false,
    this.modelCodeFailure,
    this.description = '',
    this.authenticityStatus = 'unknown',
    this.productTypeId = 0,
    this.productTypeName,
    this.brandId,
    this.brandName,
    this.brandSlug,
    this.originCountryId,
    this.originCountryName,
    this.variantCount = 0,
    this.attributeValueCount = 0,
    this.optionValueCount = 0,
  });

  final bool loading;
  final Failure? failure;
  final String name;
  final String slug;
  final String modelCode;
  final bool modelCodeGenerated;
  final bool generatingModelCode;
  final Failure? modelCodeFailure;
  final String description;
  final String authenticityStatus;
  final int productTypeId;
  final String? productTypeName;
  final int? brandId;
  final String? brandName;
  final String? brandSlug;
  final int? originCountryId;
  final String? originCountryName;
  final int variantCount;
  final int attributeValueCount;
  final int optionValueCount;

  bool get typeLocked =>
      variantCount > 0 || attributeValueCount > 0 || optionValueCount > 0;

  ProductHeaderState copyWith({
    bool? loading,
    Failure? failure,
    bool clearFailure = false,
    String? name,
    String? slug,
    String? modelCode,
    bool? modelCodeGenerated,
    bool? generatingModelCode,
    Failure? modelCodeFailure,
    bool clearModelCodeFailure = false,
    String? description,
    String? authenticityStatus,
    int? productTypeId,
    String? productTypeName,
    bool clearProductTypeName = false,
    int? brandId,
    bool clearBrand = false,
    String? brandName,
    bool clearBrandName = false,
    String? brandSlug,
    bool clearBrandSlug = false,
    int? originCountryId,
    bool clearOriginCountry = false,
    String? originCountryName,
    bool clearOriginCountryName = false,
    int? variantCount,
    int? attributeValueCount,
    int? optionValueCount,
  }) => ProductHeaderState(
    loading: loading ?? this.loading,
    failure: clearFailure ? null : failure ?? this.failure,
    name: name ?? this.name,
    slug: slug ?? this.slug,
    modelCode: modelCode ?? this.modelCode,
    modelCodeGenerated: modelCodeGenerated ?? this.modelCodeGenerated,
    generatingModelCode: generatingModelCode ?? this.generatingModelCode,
    modelCodeFailure: clearModelCodeFailure ? null : modelCodeFailure ?? this.modelCodeFailure,
    description: description ?? this.description,
    authenticityStatus: authenticityStatus ?? this.authenticityStatus,
    productTypeId: productTypeId ?? this.productTypeId,
    productTypeName: clearProductTypeName
        ? null
        : productTypeName ?? this.productTypeName,
    brandId: clearBrand ? null : brandId ?? this.brandId,
    brandName: clearBrandName ? null : brandName ?? this.brandName,
    brandSlug: clearBrandSlug ? null : brandSlug ?? this.brandSlug,
    originCountryId: clearOriginCountry
        ? null
        : originCountryId ?? this.originCountryId,
    originCountryName: clearOriginCountryName
        ? null
        : originCountryName ?? this.originCountryName,
    variantCount: variantCount ?? this.variantCount,
    attributeValueCount: attributeValueCount ?? this.attributeValueCount,
    optionValueCount: optionValueCount ?? this.optionValueCount,
  );
}
