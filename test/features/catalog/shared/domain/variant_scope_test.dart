import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';

void main() {
  final rows = [
    for (var c = 1; c <= 5; c++)
      for (var s = 1; s <= 8; s++)
        ScopedVariant(id: (c - 1) * 8 + s, colorId: c, sizeId: s),
  ];
  test('whole product, color and size scope', () {
    expect(
      VariantScopeResolver.resolve(const WholeProduct<int>(), rows).length,
      40,
    );
    expect(VariantScopeResolver.resolve(ByColors<int>({1}), rows), {
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
    });
    expect(VariantScopeResolver.resolve(BySizes<int>({1}), rows), {
      1,
      9,
      17,
      25,
      33,
    });
  });
  test('intersection, zero, stale or foreign IDs never broaden scope', () {
    expect(VariantScopeResolver.resolve(ByColorSize<int>({1}, {2, 3}), rows), {
      2,
      3,
    });
    expect(
      VariantScopeResolver.resolve(ByColorSize<int>({1}, {}), rows),
      isEmpty,
    );
    expect(VariantScopeResolver.resolve(ByColors<int>({}), rows), isEmpty);
    expect(VariantScopeResolver.resolve(BySizes<int>({99}), rows), isEmpty);
    expect(VariantScopeResolver.resolve(Variants<int>({4, 999}), rows), {4});
    expect(VariantScopeResolver.resolve(const SingleVariant<int>(9), rows), {
      9,
    });
    expect(
      VariantScopeResolver.resolve(const SingleVariant<int>(999), rows),
      isEmpty,
    );
    expect(
      VariantScopeResolver.resolve(
        const WholeProduct<int>(),
        <ScopedVariant<int>>[],
      ),
      isEmpty,
    );
  });
  test('editor key types preserve draft identity', () {
    expect(
      VariantScopeResolver.resolve(Variants<String>({'draft:x'}), [
        const ScopedVariant(id: 'id:1'),
        const ScopedVariant(id: 'draft:x'),
      ]),
      {'draft:x'},
    );
  });
}
