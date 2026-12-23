import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'closed catalog line uses server rollups and never loads variant context',
    () {
      final line = File(
        'lib/app/features/catalog/shared/presentation/line/product_line.dart',
      ).readAsStringSync();
      final list = File(
        'lib/app/features/catalog/products/presentation/cubit/products_list_cubit.dart',
      ).readAsStringSync();
      expect(line, isNot(contains('ProductContextRepository')));
      expect(line, isNot(contains('VariantRollupCalculator.calculate')));
      expect(list, contains('loadRollups'));
      expect(list, isNot(contains('ProductContextRepository')));
    },
  );
  test('sales-unit summary delegates its shared group operations', () {
    final source = File(
      'lib/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart',
    ).readAsStringSync();
    expect(source, contains('VariantRollupCalculator.groupValues'));
    expect(
      source,
      contains('VariantRollupCalculator.dominantWithFewExceptions'),
    );
  });
  test('new raw variant keyed list configurations require explicit review', () {
    // Existing SKU lists only. Do not silently add an allow-list entry.
    // Product details tables and impact previews are detail surfaces rather
    // than independent CRUD lists. Printing/barcode operations are exempt.
    const legacy = {
      'lib/app/features/costs/presentation/costs_list_config.dart':
          'Legacy server variant-cost paging; migrate to product paging before enabling grouped cost list.',
    };
    final rawRow = RegExp(
      r'rowId\s*:\s*\([^)]*\)\s*=>\s*\w+\.(?:variantId|sku)\b',
    );
    final skuColumn = RegExp(r'labelKey\s*:\s*\w+\.sku\b');
    final detected = <String>{};
    for (final entity in Directory(
      'lib/app/features',
    ).listSync(recursive: true).whereType<File>()) {
      final path = entity.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (!source.contains('CrudListConfig') ||
          !(rawRow.hasMatch(source) || skuColumn.hasMatch(source)))
        continue;
      if (path.contains('/print/') || path.contains('/barcodes/')) continue;
      detected.add(path);
      expect(
        legacy[path],
        isNotNull,
        reason: 'Use a product-first row in $path',
      );
    }
    expect(
      detected,
      legacy.keys.toSet(),
      reason: 'Remove retired raw SKU list exemptions',
    );
  });
}
