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
    // Product details tables and impact previews are detail surfaces.
    // Only explicit variant operations qualify. CAT-09 sets one independent
    // minimum/reorder quantity per warehouse + variant (B9 owner brief).
    // A product rollup cannot identify that row for editing or bulk staging.
    // INV-04 dispositions likewise act on one warehouse + variant record.
    // Its reviewed row contract is in docs/briefs/damaged_inventory.md.
    // Keep the allow-list exact: ordinary catalog lists remain prohibited.
    const exceptions = <String>{
      'lib/app/features/inventory/reorder_levels/presentation/reorder_list_config.dart',
      'lib/app/features/inventory/damaged/presentation/damaged_list_config.dart',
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
      detected.add(path);
    }
    expect(
      detected,
      exceptions,
      reason:
          'New raw SKU lists require explicit review; remove retired exemptions',
    );
  });
}
