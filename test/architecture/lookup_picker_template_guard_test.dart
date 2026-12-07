import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('details direct AppEntityPicker usage is path-allowlisted with reasons', () {
    final detailsRoot = Directory(
      '${Directory.current.path}/lib/app/features/catalog/products/details',
    );
    final allowed = <String, String>{
      'basic/presentation/sections/basic_categories_field.dart':
          'Categories are hierarchical and expose a primary-category selection with path labels.',
      'wizard/presentation/components/product_wizard_catalog_step.dart':
          'Wizard categories retain hierarchy, primary-category selection, and category path labels.',
    };

    final actual = <String>{};
    for (final file in detailsRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))) {
      final relative = file.path
          .replaceFirst('${detailsRoot.path}${Platform.pathSeparator}', '')
          .replaceAll('\\\\', '/');
      if (file.readAsStringSync().contains('AppEntityPicker<')) {
        actual.add(relative);
      }
    }

    final missingReasons = actual.difference(allowed.keys.toSet());
    expect(
      missingReasons,
      isEmpty,
      reason:
          'Add each direct AppEntityPicker file to the exact-path allowlist with a D11 reason: ${missingReasons.toList()..sort()}',
    );

    final staleEntries = allowed.keys.toSet().difference(actual);
    expect(
      staleEntries,
      isEmpty,
      reason:
          'Remove allowlist entries whose file no longer contains AppEntityPicker<: ${staleEntries.toList()..sort()}',
    );

    for (final entry in allowed.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
    }
  });
}
