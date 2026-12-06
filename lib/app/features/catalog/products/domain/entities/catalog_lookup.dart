import 'package:equatable/equatable.dart';

enum CatalogLookupKind {
  productTypes('product_types'),
  brands('brands'),
  countries('countries'),
  categories('categories'),
  genders('genders'),
  colors('colors'),
  units('units'),
  ageGroups('age_groups'),
  seasons('seasons'),
  collections('collections'),
  sports('sports'),
  tags('tags'),
  materials('materials'),
  fabricTypes('fabric_types'),
  careInstructions('care_instructions');

  const CatalogLookupKind(this.table);
  final String table;

  LookupKindCapabilities get capabilities => switch (this) {
    CatalogLookupKind.productTypes => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.brands => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.countries => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.categories => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
      supportsLevelFilter: true,
    ),
    CatalogLookupKind.genders => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.colors => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.units => const LookupKindCapabilities(
      supportsCodeFilter: false,
      supportsSortByName: true,
      supportsSortByCode: false,
    ),
    CatalogLookupKind.ageGroups => const LookupKindCapabilities(
      supportsCodeFilter: false,
      supportsSortByName: true,
      supportsSortByCode: false,
    ),
    CatalogLookupKind.seasons => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.collections => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.sports => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.tags => const LookupKindCapabilities(
      supportsCodeFilter: false,
      supportsSortByName: true,
      supportsSortByCode: false,
    ),
    CatalogLookupKind.materials => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.fabricTypes => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.careInstructions => const LookupKindCapabilities(
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
  };

  bool get isServerPaged =>
      this == CatalogLookupKind.brands || this == CatalogLookupKind.categories;
}

class LookupKindCapabilities {
  const LookupKindCapabilities({
    required this.supportsCodeFilter,
    required this.supportsSortByName,
    required this.supportsSortByCode,
    this.supportsLevelFilter = false,
  });

  final bool supportsCodeFilter;
  final bool supportsSortByName;
  final bool supportsSortByCode;
  final bool supportsLevelFilter;
}

class CatalogLookup extends Equatable {
  const CatalogLookup({
    required this.id,
    required this.name,
    this.code,
    this.parentId,
    this.sortOrder,
  });

  final int id;
  final String name;
  final String? code;
  final int? parentId;
  final int? sortOrder;

  @override
  List<Object?> get props => [id, name, code, parentId, sortOrder];
}
