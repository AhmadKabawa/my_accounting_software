import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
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
}
