import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/validation/slug.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_generator.dart';

void main() {
  test('generates a valid six-character base36 suffix', () {
    final generator = ProductSlugGenerator(random: Random(7));
    final value = generator.generate(brandSlug: 'vaude', modelCode: 'TS-100');

    expect(value, matches(Slug.pattern));
    expect(value.split('-').last, hasLength(6));
    expect(value, startsWith('vaude-ts-100-'));
  });

  test('does not transliterate Arabic model codes', () {
    final generator = ProductSlugGenerator(random: Random(11));
    final value = generator.generate(brandSlug: null, modelCode: 'قميص');

    expect(value, matches(Slug.pattern));
    expect(value, startsWith('p-'));
    expect(value.split('-').last, hasLength(6));
  });

  test('uses brand prefix and omits an empty model segment', () {
    final value = ProductSlugGenerator(random: Random(3)).generate(
      brandSlug: 'brand-one',
      modelCode: '',
    );

    expect(value, matches(Slug.pattern));
    expect(value, startsWith('brand-one-'));
    expect(value.split('-'), hasLength(3));
  });
}
