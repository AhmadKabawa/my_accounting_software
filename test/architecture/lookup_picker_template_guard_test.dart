import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'details direct AppEntityPicker usage is path-allowlisted with reasons',
    () {
      final detailsRoot = Directory(
        '${Directory.current.path}/lib/app/features/catalog/products/details',
      );
      final allowed = <String, String>{
        'basic/presentation/sections/basic_categories_field.dart':
            'Hierarchical categories require category paths and primary-category selection.',
        'wizard/presentation/components/product_wizard_catalog_step.dart':
            'Wizard categories retain hierarchy and primary-category selection.',
      };

      final actual = <String>{};
      for (final file
          in detailsRoot
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart'))) {
        final relative = file.path.replaceFirst(
          '${detailsRoot.path}${Platform.pathSeparator}',
          '',
        );
        if (file.readAsStringSync().contains('AppEntityPicker<')) {
          actual.add(relative);
        }
      }

      final missingReasons = actual.difference(allowed.keys.toSet());
      expect(
        missingReasons,
        isEmpty,
        reason:
            'Unlisted direct picker files: ${missingReasons.toList()..sort()}',
      );

      final staleEntries = allowed.keys.toSet().difference(actual);
      expect(
        staleEntries,
        isEmpty,
        reason:
            'Stale picker allowlist entries: ${staleEntries.toList()..sort()}',
      );

      for (final entry in allowed.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: entry.key);
      }
    },
  );
}
