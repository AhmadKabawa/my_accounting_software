import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

void main() {
  test('copyWith overrides labels and nullable quick-add key', () {
    final updated = LookupFieldSpecs.brand.copyWith(
      labelKey: ProductBasicKeys.gendersLabel,
      clearQuickAddLabelKey: true,
      selectionMode: LookupFieldSelectionMode.multi,
      showCode: false,
      showFilters: false,
      showSort: false,
      clearable: false,
    );

    expect(updated.kind, CatalogLookupKind.brands);
    expect(updated.labelKey, ProductBasicKeys.gendersLabel);
    expect(updated.quickAddLabelKey, isNull);
    expect(updated.selectionMode, LookupFieldSelectionMode.multi);
    expect(updated.showCode, isFalse);
    expect(updated.showFilters, isFalse);
    expect(updated.showSort, isFalse);
    expect(updated.clearable, isFalse);
  });

  test('copyWith preserves unspecified spec values', () {
    final updated = LookupFieldSpecs.brand.copyWith(
      labelKey: ProductBasicKeys.gendersLabel,
    );

    expect(updated.kind, CatalogLookupKind.brands);
    expect(updated.quickAddLabelKey, ProductBasicKeys.quickAddBrandLabel);
    expect(updated.showCode, isTrue);
    expect(updated.showFilters, isTrue);
    expect(updated.showSort, isTrue);
  });

  test(
    'primary category label is distinct from the category multi-picker label',
    () {
      expect(ProductBasicKeys.categoriesLabel.ar, 'التصنيفات');
      expect(ProductBasicKeys.primaryCategoryLabel.ar, 'التصنيف الأساسي');
      expect(
        ProductBasicKeys.categoriesLabel,
        isNot(ProductBasicKeys.primaryCategoryLabel),
      );
    },
  );

  test('gender spec uses the gender quick-create localization key', () {
    expect(
      LookupFieldSpecs.gender.quickAddLabelKey,
      ProductBasicKeys.quickAddGenderLabel,
    );
  });

  test('color and unit specs use catalog lookup kinds', () {
    expect(LookupFieldSpecs.color.kind, CatalogLookupKind.colors);
    expect(LookupFieldSpecs.unit.kind, CatalogLookupKind.units);
  });

  test('all remaining catalog lookup kinds have translated field specs', () {
    final specs = <CatalogLookupKind, LookupFieldSpec>{
      CatalogLookupKind.ageGroups: LookupFieldSpecs.ageGroups,
      CatalogLookupKind.seasons: LookupFieldSpecs.seasons,
      CatalogLookupKind.collections: LookupFieldSpecs.collections,
      CatalogLookupKind.sports: LookupFieldSpecs.sports,
      CatalogLookupKind.tags: LookupFieldSpecs.tags,
      CatalogLookupKind.materials: LookupFieldSpecs.materials,
      CatalogLookupKind.fabricTypes: LookupFieldSpecs.fabricTypes,
      CatalogLookupKind.careInstructions: LookupFieldSpecs.careInstructions,
    };

    expect(specs.keys, hasLength(8));
    for (final entry in specs.entries) {
      expect(entry.value.kind, entry.key);
      expect(entry.value.labelKey.ar, isNotEmpty);
      expect(entry.value.labelKey.en, isNotEmpty);
      expect(entry.value.quickAddLabelKey, isNotNull);
      expect(
        QuickAddCoordinator.quickCreateKindFor(entry.key),
        isNotNull,
        reason:
            '${entry.key} has a full editor registered by AppQuickCreateLauncher.',
      );
    }
  });

  test(
    'unit, age group and tag capabilities do not expose code filtering or sorting',
    () {
      for (final kind in [
        CatalogLookupKind.units,
        CatalogLookupKind.ageGroups,
        CatalogLookupKind.tags,
      ]) {
        expect(kind.capabilities.supportsCodeFilter, isFalse);
        expect(kind.capabilities.supportsSortByCode, isFalse);
      }
    },
  );
}
