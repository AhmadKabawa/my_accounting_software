import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';

void main() {
  const resolver = SizeGroupSuggestionResolver();
  const links = [
    SizeGroupSuggestionLink(sizeGroupId: 10, genderId: null, sortOrder: 2),
    SizeGroupSuggestionLink(sizeGroupId: 11, genderId: 1, sortOrder: 1),
    SizeGroupSuggestionLink(sizeGroupId: 12, genderId: 2, sortOrder: 3),
    SizeGroupSuggestionLink(sizeGroupId: 13, genderId: 3, sortOrder: 0),
  ];

  test('uses exact gender links before generic links', () {
    expect(resolver.resolve(selectedGenderIds: [1], links: links), [11]);
  });

  test('falls back to generic links for a gender without exact links', () {
    expect(resolver.resolve(selectedGenderIds: [3], links: links), [13]);
  });

  test('uses generic links when no gender is selected', () {
    expect(resolver.resolve(selectedGenderIds: [], links: links), [10]);
  });

  test('combines per-gender suggestions and orders by sort order then id', () {
    expect(resolver.resolve(selectedGenderIds: [1, 2], links: links), [11, 12]);
  });

  test('uses group name as the stable tie-breaker for equal sort order', () {
    const sameOrder = [
      SizeGroupSuggestionLink(sizeGroupId: 11, genderId: 1, sortOrder: 1),
      SizeGroupSuggestionLink(sizeGroupId: 12, genderId: 2, sortOrder: 1),
    ];
    expect(
      resolver.resolve(
        selectedGenderIds: [1, 2],
        links: sameOrder,
        groupNames: const {11: 'Zulu', 12: 'Alpha'},
      ),
      [12, 11],
    );
  });
}
