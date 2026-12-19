import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';

import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create/product_quick_create_key_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

abstract final class LookupFieldSpecs {
  static const product = LookupFieldSpec(
    kind: CatalogLookupKind.products,
    labelKey: ProductBasicKeys.nameLabel,
  );

  static const color = LookupFieldSpec(
    kind: CatalogLookupKind.colors,
    labelKey: ProductBasicKeys.colorLabel,
  );

  static const unit = LookupFieldSpec(
    kind: CatalogLookupKind.units,
    labelKey: ProductBasicKeys.unitLabel,
  );
  static const category = LookupFieldSpec(
    kind: CatalogLookupKind.categories,
    labelKey: ProductBasicKeys.categoriesLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddCategoryLabel,
    selectionMode: LookupFieldSelectionMode.multi,
  );

  static const brand = LookupFieldSpec(
    kind: CatalogLookupKind.brands,
    labelKey: ProductBasicKeys.brandLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddBrandLabel,
  );

  static final productType = LookupFieldSpec(
    kind: CatalogLookupKind.productTypes,
    labelKey: ProductBasicKeys.productTypeLabel,
    quickAddLabelKey: ProductQuickCreateKeyResolver.nameLabel(
      QuickCreateSpecs.productType,
    ),
    clearable: false,
  );

  static const country = LookupFieldSpec(
    kind: CatalogLookupKind.countries,
    labelKey: ProductBasicKeys.originCountryLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddCountryLabel,
  );

  static const sizeGroup = LookupFieldSpec(
    kind: CatalogLookupKind.sizeGroups,
    labelKey: ProductBasicKeys.sizeGroupLabel,
    clearable: false,
  );

  static const size = LookupFieldSpec(
    kind: CatalogLookupKind.sizes,
    labelKey: ProductBasicKeys.sizeSelectionLabel,
    selectionMode: LookupFieldSelectionMode.multi,
  );

  static const gender = LookupFieldSpec(
    kind: CatalogLookupKind.genders,
    labelKey: ProductBasicKeys.gendersLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddGenderLabel,
    selectionMode: LookupFieldSelectionMode.multi,
  );

  static const ageGroups = LookupFieldSpec(
    kind: CatalogLookupKind.ageGroups,
    labelKey: ProductBasicKeys.ageGroupsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddAgeGroupLabel,
    showCode: false,
  );

  static const seasons = LookupFieldSpec(
    kind: CatalogLookupKind.seasons,
    labelKey: ProductBasicKeys.seasonsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddSeasonLabel,
  );

  static const collections = LookupFieldSpec(
    kind: CatalogLookupKind.collections,
    labelKey: ProductBasicKeys.collectionsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddCollectionLabel,
  );

  static const sports = LookupFieldSpec(
    kind: CatalogLookupKind.sports,
    labelKey: ProductBasicKeys.sportsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddSportLabel,
  );

  static const tags = LookupFieldSpec(
    kind: CatalogLookupKind.tags,
    labelKey: ProductBasicKeys.tagsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddTagLabel,
  );

  static const materials = LookupFieldSpec(
    kind: CatalogLookupKind.materials,
    labelKey: ProductBasicKeys.materialsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddMaterialLabel,
  );

  static const fabricTypes = LookupFieldSpec(
    kind: CatalogLookupKind.fabricTypes,
    labelKey: ProductBasicKeys.fabricTypesLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddFabricTypeLabel,
  );

  static const careInstructions = LookupFieldSpec(
    kind: CatalogLookupKind.careInstructions,
    labelKey: ProductBasicKeys.careInstructionsLabel,
    quickAddLabelKey: ProductBasicKeys.quickAddCareInstructionLabel,
  );
}
