import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

enum ProductWizardStatus {
  initial,
  validating,
  validationError,
  lookupError,
  creating,
  failure,
  success,
}

class ProductWizardState extends Equatable {
  const ProductWizardState({
    this.step = 0,
    this.status = ProductWizardStatus.initial,
    this.name = '',
    this.modelCode = '',
    this.modelCodeGenerated = false,
    this.generatingModelCode = false,
    this.productTypeId,
    this.productTypeName,
    this.brandId,
    this.brandName,
    this.originCountryId,
    this.originCountryName,
    this.authenticityStatus = 'unknown',
    this.description = '',
    this.categoryIds = const {},
    this.categoryNames = const {},
    this.primaryCategoryId,
    this.genderIds = const {},
    this.failure,
    this.productId,
    this.slug,
  });

  final int step;
  final ProductWizardStatus status;
  final String name;
  final String modelCode;
  final bool modelCodeGenerated;
  final bool generatingModelCode;
  final int? productTypeId;
  final String? productTypeName;
  final int? brandId;
  final String? brandName;
  final int? originCountryId;
  final String? originCountryName;
  final String authenticityStatus;
  final String description;
  final Set<int> categoryIds;
  final Map<int, String> categoryNames;
  final int? primaryCategoryId;
  final Set<int> genderIds;
  final Failure? failure;
  final int? productId;
  final String? slug;

  bool get isBusy =>
      status == ProductWizardStatus.validating ||
      status == ProductWizardStatus.creating ||
      generatingModelCode;

  ProductWizardState copyWith({
    int? step,
    ProductWizardStatus? status,
    String? name,
    String? modelCode,
    bool? modelCodeGenerated,
    bool? generatingModelCode,
    int? productTypeId,
    String? productTypeName,
    bool clearProductType = false,
    int? brandId,
    String? brandName,
    bool clearBrand = false,
    int? originCountryId,
    String? originCountryName,
    bool clearOriginCountry = false,
    String? authenticityStatus,
    String? description,
    Set<int>? categoryIds,
    Map<int, String>? categoryNames,
    int? primaryCategoryId,
    bool clearPrimaryCategory = false,
    Set<int>? genderIds,
    Failure? failure,
    bool clearFailure = false,
    int? productId,
    String? slug,
  }) => ProductWizardState(
    step: step ?? this.step,
    status: status ?? this.status,
    name: name ?? this.name,
    modelCode: modelCode ?? this.modelCode,
    modelCodeGenerated: modelCodeGenerated ?? this.modelCodeGenerated,
    generatingModelCode: generatingModelCode ?? this.generatingModelCode,
    productTypeId: clearProductType
        ? null
        : productTypeId ?? this.productTypeId,
    productTypeName: clearProductType
        ? null
        : productTypeName ?? this.productTypeName,
    brandId: clearBrand ? null : brandId ?? this.brandId,
    brandName: clearBrand ? null : brandName ?? this.brandName,
    originCountryId: clearOriginCountry
        ? null
        : originCountryId ?? this.originCountryId,
    originCountryName: clearOriginCountry
        ? null
        : originCountryName ?? this.originCountryName,
    authenticityStatus: authenticityStatus ?? this.authenticityStatus,
    description: description ?? this.description,
    categoryIds: categoryIds ?? this.categoryIds,
    categoryNames: categoryNames ?? this.categoryNames,
    primaryCategoryId: clearPrimaryCategory
        ? null
        : primaryCategoryId ?? this.primaryCategoryId,
    genderIds: genderIds ?? this.genderIds,
    failure: clearFailure ? null : failure ?? this.failure,
    productId: productId ?? this.productId,
    slug: slug ?? this.slug,
  );

  @override
  List<Object?> get props => [
    step,
    status,
    name,
    modelCode,
    modelCodeGenerated,
    generatingModelCode,
    productTypeId,
    productTypeName,
    brandId,
    brandName,
    originCountryId,
    originCountryName,
    authenticityStatus,
    description,
    categoryIds,
    categoryNames,
    primaryCategoryId,
    genderIds,
    failure,
    productId,
    slug,
  ];
}
