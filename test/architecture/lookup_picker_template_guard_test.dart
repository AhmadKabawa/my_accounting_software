import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'direct AppEntityPicker usage is restricted to exact documented files',
    () {
      final root = Directory(
        '\${Directory.current.path}/lib/app/features/catalog/products/details',
      );
      final allowed = <String, String>{
        'basic/presentation/sections/basic_categories_field.dart':
            'Category hierarchy and primary-category selection are specialized.',
        'basic/presentation/sections/basic_lookup_field.dart':
            'Legacy wrapper retained until all external consumers are removed.',
        'colors/presentation/components/product_color_editor_component_fields.dart':
            'Color editor uses its own multi-field component and color model.',
        'colors/presentation/sections/product_color_reference_picker.dart':
            'Color reference selection has color-specific behavior.',
        'sizes/presentation/sections/sizes_group_picker.dart':
            'Size groups are a specialized relation picker.',
        'sizes/presentation/sections/sizes_selected_group_card.dart':
            'Selected size-group editing is a specialized relation flow.',
        'shared/presentation/lookup_picker_field.dart':
            'This is the shared LookupPickerField implementation boundary.',
        'wizard/presentation/components/product_wizard_catalog_step.dart':
            'Wizard category hierarchy preserves primary-category behavior.',
      };

      final actual = <String>{};
      for (final file in root
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))) {
        final relative = file.path
            .replaceFirst('\${root.path}\${Platform.pathSeparator}', '')
            .replaceAll(Platform.pathSeparator, '/');
        if (file.readAsStringSync().contains('AppEntityPicker<')) {
          actual.add(relative);
        }
      }

      final unlisted = actual.difference(allowed.keys.toSet());
      expect(
        unlisted,
        isEmpty,
        reason: 'Direct picker usages need exact-path exceptions: $unlisted',
      );

      final stale = allowed.keys.toSet().difference(actual);
      expect(
        stale,
        isEmpty,
        reason: 'Remove exceptions after their direct picker usage is migrated.',
      );

      for (final entry in allowed.entries) {
        expect(
          entry.key.endsWith('/'),
          isFalse,
          reason: 'Directory-wide exceptions are forbidden: \${entry.key}',
        );
        expect(entry.value.trim(), isNotEmpty, reason: entry.key);
      }
    },
  );
}
