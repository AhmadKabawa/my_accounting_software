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
        'basic/presentation/sections/basic_lookup_field.dart':
            'Legacy wrapper retained only until WP3 consumer migration and zero-reference audit are complete.',
        'basic/presentation/sections/catalog_placement_block.dart':
            'Temporary WP3 migration target: the duplicated gender picker is replaced by LookupPickerField.',
        'colors/presentation/components/product_color_editor_component_fields.dart':
            'Deferred to the next migration round: color-specific placement and composition UI.',
        'colors/presentation/sections/product_color_reference_picker.dart':
            'Deferred to the next migration round: color-specific picker behavior.',
        'shared/presentation/lookup_picker_field.dart':
            'Sanctioned shared adapter: this is the implementation that composes Core AppEntityPicker.',
        'sizes/presentation/sections/sizes_group_picker.dart':
            'Deferred to the next migration round: size-system group selection behavior.',
        'sizes/presentation/sections/sizes_selected_group_card.dart':
            'Deferred to the next migration round: selected size-group presentation.',
        'wizard/presentation/components/product_wizard_catalog_step.dart':
            'Wizard categories retain hierarchy and primary-category selection.',
        'wizard/presentation/components/product_wizard_basics_step.dart':
            'Temporary WP3 migration target: single lookups and gender are moved to shared picker fields.',
      };

      final actual = <String>{};
      for (final file in detailsRoot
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
        reason: 'Unlisted direct picker files: ${missingReasons.toList()..sort()}',
      );

      final staleEntries = allowed.keys.toSet().difference(actual);
      expect(
        staleEntries,
        isEmpty,
        reason: 'Stale picker allowlist entries: ${staleEntries.toList()..sort()}',
      );

      for (final entry in allowed.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: entry.key);
      }
    },
  );
}
