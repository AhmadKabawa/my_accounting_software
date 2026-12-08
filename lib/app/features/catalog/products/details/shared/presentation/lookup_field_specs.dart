import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create/product_quick_create_key_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

abstract final class LookupFieldSpecs {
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
}
