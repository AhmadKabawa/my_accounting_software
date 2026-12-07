import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('direct picker usage has exact documented exceptions', () {
    final root = Directory(
      Directory.current.path +
          Platform.pathSeparator +
          'lib/app/features/catalog/products/details',
    );
    final allowed = <String, String>{
      'basic/presentation/sections/basic_categories_field.dart':
          'Category hierarchy and primary-category selection.',
      'basic/presentation/sections/basic_lookup_field.dart':
          'Legacy wrapper pending removal after consumer audit.',
      'colors/presentation/components/product_color_editor_component_fields.dart':
          'Color editor has specialized multi-field behavior.',
      'colors/presentation/sections/product_color_reference_picker.dart':
          'Color reference picker has color-specific behavior.',
      'sizes/presentation/sections/sizes_group_picker.dart':
          'Size groups are a specialized relation picker.',
      'sizes/presentation/sections/sizes_selected_group_card.dart':
          'Selected size-group editing is a specialized relation flow.',
      'shared/presentation/lookup_picker_field.dart':
          'Shared LookupPickerField implementation boundary.',
      'wizard/presentation/components/product_wizard_catalog_step.dart':
          'Wizard category hierarchy preserves primary-category behavior.',
    };

    final actual = <String>{};
    final files = root.listSync(recursive: true).whereType<File>();
    for (final file in files) {
      if (!file.path.endsWith('.dart')) continue;
      final relative = file.path
          .replaceFirst(root.path + Platform.pathSeparator, '')
          .replaceAll(Platform.pathSeparator, '/');
      if (file.readAsStringSync().contains('AppEntityPicker<')) {
        actual.add(relative);
      }
    }

    final unlisted = actual.difference(allowed.keys.toSet());
    expect(unlisted, isEmpty);

    final stale = allowed.keys.toSet().difference(actual);
    expect(stale, isEmpty);

    for (final entry in allowed.entries) {
      expect(entry.key.endsWith('/'), isFalse);
      expect(entry.value.trim().isNotEmpty, isTrue);
    }
  });
}
