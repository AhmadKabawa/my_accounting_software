import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_name_suggester.dart';

void main() {
  const suggester = ProductColorNameSuggester();

  test('suggests the reference name when the product name is empty', () {
    expect(
      suggester.suggest(
        currentName: '',
        previousSuggestion: null,
        referenceNames: [' Navy '],
      ),
      'Navy',
    );
  });

  test(
    'updates its previous suggestion when the selected components change',
    () {
      expect(
        suggester.suggest(
          currentName: 'Navy',
          previousSuggestion: 'Navy',
          referenceNames: ['Navy', 'White'],
        ),
        'Navy + White',
      );
    },
  );

  test('does not overwrite a manually edited product color name', () {
    expect(
      suggester.suggest(
        currentName: 'Midnight',
        previousSuggestion: 'Navy',
        referenceNames: ['Navy', 'White'],
      ),
      isNull,
    );
  });

  test('ignores empty names and removes repeated reference labels', () {
    expect(
      suggester.suggest(
        currentName: '',
        previousSuggestion: null,
        referenceNames: [' Navy ', '', 'Navy', 'White'],
      ),
      'Navy + White',
    );
  });
}
