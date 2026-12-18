import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sales units tabs and task forms use shared typography', () {
    final files = Directory(
      'lib/app/features/catalog/products',
    ).listSync(recursive: true).whereType<File>();
    final checked = <String>[];
    final violations = <String>[];
    final token = RegExp(r'\bAppTextType\b');
    for (final file in files) {
      final name = file.uri.pathSegments.last;
      if (!name.endsWith('.dart') ||
          name == 'sales_units_text_styles.dart' ||
          name.contains('summary')) {
        continue;
      }
      final belongsToTabs =
          name.contains('sales_units') ||
          name.contains('control_panel') ||
          name.startsWith('product_pricing_overview_section') ||
          const {
            'price_column_set.dart',
            'variants_barcode_quantity_column_sets.dart',
            'barcode_variants_list_content.dart',
            'barcode_section_actions.dart',
            'barcodes_block_content.dart',
            'barcode_scan_bar.dart',
          }.contains(name);
      if (!belongsToTabs) continue;
      checked.add(name);
      if (token.hasMatch(file.readAsStringSync())) violations.add(file.path);
    }
    expect(checked, contains('sales_units_control_panel.dart'));
    expect(checked, contains('variants_barcode_quantity_column_sets.dart'));
    expect(violations, isEmpty);
  });
}
