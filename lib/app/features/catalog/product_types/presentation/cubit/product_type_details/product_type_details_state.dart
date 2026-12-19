import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';

enum ProductTypeDetailsSection {
  sizeGroups,
  attributes,
  optionSets,
  careInstructions,
}

enum ProductTypeSectionStatus { unloaded, loading, loaded, failed }

class ProductTypeSectionSnapshot extends Equatable {
  const ProductTypeSectionSnapshot({
    this.status = ProductTypeSectionStatus.loaded,
    this.processingKeys = const {},
    this.failure,
  });

  final ProductTypeSectionStatus status;
  final Set<String> processingKeys;
  final Failure? failure;

  ProductTypeSectionSnapshot copyWith({
    ProductTypeSectionStatus? status,
    Set<String>? processingKeys,
    Failure? failure,
    bool clearFailure = false,
  }) => ProductTypeSectionSnapshot(
    status: status ?? this.status,
    processingKeys: processingKeys ?? this.processingKeys,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, processingKeys, failure];
}

sealed class ProductTypeDetailsState extends Equatable {
  const ProductTypeDetailsState();
}

final class ProductTypeDetailsInitial extends ProductTypeDetailsState {
  const ProductTypeDetailsInitial();
  @override
  List<Object?> get props => [];
}

final class ProductTypeDetailsLoading extends ProductTypeDetailsState {
  const ProductTypeDetailsLoading();
  @override
  List<Object?> get props => [];
}

final class ProductTypeDetailsFailed extends ProductTypeDetailsState {
  const ProductTypeDetailsFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

final class ProductTypeDetailsLoaded extends ProductTypeDetailsState {
  const ProductTypeDetailsLoaded({
    required this.productType,
    required this.productTypeId,
    required this.sizeGroups,
    required this.attributes,
    required this.optionSets,
    required this.careInstructions,
    required this.sizeGroupOptions,
    required this.attributeOptions,
    required this.optionSetOptions,
    required this.genderOptions,
    this.careInstructionOptions = const [],
    this.sections = const {},
    this.optionStates = const {},
    this.processing = const {},
    this.updateFailure,
    this.publishedProductCount,
  });

  final ProductType productType;
  final int productTypeId;
  final List<ProductTypeSizeGroupLink> sizeGroups;
  final List<ProductTypeAttributeLink> attributes;
  final List<ProductTypeOptionSetLink> optionSets;
  final List<ProductTypeCareInstructionLink> careInstructions;
  final List<ProductTypeLinkOption> sizeGroupOptions;
  final List<ProductTypeLinkOption> attributeOptions;
  final List<ProductTypeLinkOption> optionSetOptions;
  final List<ProductTypeLinkOption> genderOptions;
  final List<ProductTypeLinkOption> careInstructionOptions;
  final Map<ProductTypeDetailsSection, ProductTypeSectionSnapshot> sections;
  final Map<ProductTypeDetailsSection, ProductTypeSectionSnapshot> optionStates;
  final Set<String> processing;
  final Failure? updateFailure;
  final int? publishedProductCount;

  ProductTypeSectionSnapshot section(ProductTypeDetailsSection value) =>
      sections[value] ?? const ProductTypeSectionSnapshot();
  ProductTypeSectionSnapshot optionState(ProductTypeDetailsSection value) =>
      optionStates[value] ??
      const ProductTypeSectionSnapshot(
        status: ProductTypeSectionStatus.unloaded,
      );

  ProductTypeDetailsLoaded copyWith({
    ProductType? productType,
    List<ProductTypeSizeGroupLink>? sizeGroups,
    List<ProductTypeAttributeLink>? attributes,
    List<ProductTypeOptionSetLink>? optionSets,
    List<ProductTypeCareInstructionLink>? careInstructions,
    List<ProductTypeLinkOption>? sizeGroupOptions,
    List<ProductTypeLinkOption>? attributeOptions,
    List<ProductTypeLinkOption>? optionSetOptions,
    List<ProductTypeLinkOption>? genderOptions,
    List<ProductTypeLinkOption>? careInstructionOptions,
    Map<ProductTypeDetailsSection, ProductTypeSectionSnapshot>? sections,
    Map<ProductTypeDetailsSection, ProductTypeSectionSnapshot>? optionStates,
    Set<String>? processing,
    Failure? updateFailure,
    bool clearUpdateFailure = false,
    int? publishedProductCount,
    bool clearPublishedProductCount = false,
  }) => ProductTypeDetailsLoaded(
    productType: productType ?? this.productType,
    productTypeId: productTypeId,
    sizeGroups: sizeGroups ?? this.sizeGroups,
    attributes: attributes ?? this.attributes,
    optionSets: optionSets ?? this.optionSets,
    careInstructions: careInstructions ?? this.careInstructions,
    sizeGroupOptions: sizeGroupOptions ?? this.sizeGroupOptions,
    attributeOptions: attributeOptions ?? this.attributeOptions,
    optionSetOptions: optionSetOptions ?? this.optionSetOptions,
    genderOptions: genderOptions ?? this.genderOptions,
    careInstructionOptions:
        careInstructionOptions ?? this.careInstructionOptions,
    sections: sections ?? this.sections,
    optionStates: optionStates ?? this.optionStates,
    processing: processing ?? this.processing,
    updateFailure: clearUpdateFailure
        ? null
        : updateFailure ?? this.updateFailure,
    publishedProductCount: clearPublishedProductCount
        ? null
        : publishedProductCount ?? this.publishedProductCount,
  );

  @override
  List<Object?> get props => [
    productType,
    productTypeId,
    sizeGroups,
    attributes,
    optionSets,
    careInstructions,
    sizeGroupOptions,
    attributeOptions,
    optionSetOptions,
    genderOptions,
    careInstructionOptions,
    sections,
    optionStates,
    processing,
    updateFailure,
    publishedProductCount,
  ];
}
