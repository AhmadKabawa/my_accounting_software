import 'dart:math';

import 'package:accounting_software/app/core/foundation/validation/slug.dart';

/// Creates the CAT-02 draft slug without transliterating user-entered Arabic.
class ProductSlugGenerator {
  ProductSlugGenerator({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  String generate({String? brandSlug, String? modelCode}) {
    final brand = Slug.from(brandSlug ?? '').isEmpty
        ? 'p'
        : Slug.from(brandSlug!);
    final model = Slug.from(modelCode ?? '');
    final suffix = _random
        .nextInt(2176782336)
        .toRadixString(36)
        .padLeft(6, '0');
    final prefix = [brand, if (model.isNotEmpty) model].join('-');
    return '$prefix-$suffix';
  }
}
