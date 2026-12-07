import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_filter_presets.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';

void main() {
  test('empty filter state maps to no code filter and any level', () {
    expect(
      LookupFilterPresets.toQuery(const {}),
      (hasCode: null, level: LookupLevel.any),
    );
  });

  test('with-code selection maps to true', () {
    expect(
      LookupFilterPresets.toQuery({
        'with_code': {'with_code'},
      }).hasCode,
      isTrue,
    );
  });

  test('without-code selection maps to false', () {
    expect(
      LookupFilterPresets.toQuery({
        'with_code': {'without_code'},
      }).hasCode,
      isFalse,
    );
  });

  test('both code selections map to no server code filter', () {
    expect(
      LookupFilterPresets.toQuery({
        'with_code': {'with_code', 'without_code'},
      }).hasCode,
      isNull,
    );
  });

  test('top-level and subcategory selections map to their levels', () {
    expect(
      LookupFilterPresets.toQuery({
        'category_level': {'top_level'},
      }).level,
      LookupLevel.rootsOnly,
    );
    expect(
      LookupFilterPresets.toQuery({
        'category_level': {'subcategory'},
      }).level,
      LookupLevel.childrenOnly,
    );
    expect(
      LookupFilterPresets.toQuery({
        'category_level': {'top_level', 'subcategory'},
      }).level,
      LookupLevel.any,
    );
  });
}
