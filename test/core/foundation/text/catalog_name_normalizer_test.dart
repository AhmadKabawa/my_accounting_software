import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/text/catalog_name_normalizer.dart';

void main() {
  group('CatalogNameNormalizer', () {
    test('normalizes Arabic alef, ya, ta marbuta and tatweel', () {
      expect(
        CatalogNameNormalizer.normalize('آفاقـ للتجارة'),
        CatalogNameNormalizer.normalize('افاق للتجاره'),
      );
    });

    test('collapses repeated whitespace and ignores case', () {
      expect(
        CatalogNameNormalizer.normalize('  Acme   SPORTS  '),
        'acme sports',
      );
    });

    test('normalizes mixed Arabic and Latin names consistently', () {
      expect(
        CatalogNameNormalizer.normalize('Acme شركة'),
        CatalogNameNormalizer.normalize('ACME   شركه'),
      );
    });
  });
}
