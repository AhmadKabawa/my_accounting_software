import 'package:equatable/equatable.dart';

enum CatalogLookupKind {
  products('products'),
  productTypes('product_types'),
  brands('brands'),
  countries('countries'),
  categories('categories'),
  sizeGroups('size_groups'),
  sizes('sizes'),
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
    CatalogLookupKind.products => const LookupKindCapabilities(
      serverPaged: true,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.productTypes => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.brands => const LookupKindCapabilities(
      serverPaged: true,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.countries => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.categories => const LookupKindCapabilities(
      serverPaged: true,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
      supportsLevelFilter: true,
    ),
    CatalogLookupKind.sizeGroups => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.sizes => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
      supportsParentFilter: true,
    ),
    CatalogLookupKind.genders => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.colors => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.units => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: false,
      supportsSortByName: true,
      supportsSortByCode: false,
    ),
    CatalogLookupKind.ageGroups => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: false,
      supportsSortByName: true,
      supportsSortByCode: false,
    ),
    CatalogLookupKind.seasons => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.collections => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.sports => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.tags => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: false,
      supportsSortByName: true,
      supportsSortByCode: false,
    ),
    CatalogLookupKind.materials => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.fabricTypes => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
    CatalogLookupKind.careInstructions => const LookupKindCapabilities(
      serverPaged: false,
      supportsCodeFilter: true,
      supportsSortByName: true,
      supportsSortByCode: true,
    ),
  };

  bool get isServerPaged => capabilities.serverPaged;
}

class LookupKindCapabilities {
  const LookupKindCapabilities({
    required this.serverPaged,
    required this.supportsCodeFilter,
    required this.supportsSortByName,
    required this.supportsSortByCode,
    this.supportsLevelFilter = false,
    this.supportsParentFilter = false,
  });

  final bool serverPaged;
  final bool supportsCodeFilter;
  final bool supportsSortByName;
  final bool supportsSortByCode;
  final bool supportsLevelFilter;
  final bool supportsParentFilter;
}

class CatalogLookup extends Equatable {
  const CatalogLookup({
    required this.id,
    required this.name,
    this.code,
    this.parentId,
    this.sortOrder,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String? code;
  final int? parentId;
  final int? sortOrder;
  final bool isActive;

  @override
  List<Object?> get props => [id, name, code, parentId, sortOrder, isActive];
}
