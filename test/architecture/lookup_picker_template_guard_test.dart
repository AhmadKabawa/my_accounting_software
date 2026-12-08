import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('direct AppEntityPicker usage is limited to documented exact paths', () {
    final root = Directory(
      '${Directory.current.path}/lib/app/features/catalog/products/details',
    );
    final exceptions = <String, String>{
      'basic/presentation/sections/basic_categories_field.dart':
          'Category hierarchy and the primary-category selection flow remain a dedicated design.',
      'wizard/presentation/components/product_wizard_catalog_step.dart':
          'The wizard catalog step retains category hierarchy, primary category, and navigation paths.',
      'colors/presentation/components/product_color_editor_component_fields.dart':
          'Color component lookup fields remain deferred to the next migration round.',
      'colors/presentation/sections/product_color_reference_picker.dart':
          'Color reference selection is deferred to the next migration round.',
      'sizes/presentation/sections/sizes_group_picker.dart':
          'Size-group selection is deferred to the next migration round.',
      'sizes/presentation/sections/sizes_selected_group_card.dart':
          'The selected size-group editor remains deferred to the next migration round.',
      'shared/presentation/lookup_picker_field.dart':
          'This file implements the shared LookupPickerField template itself.',
    };

    final dartFiles = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    final sources = <String, String>{};
    for (final file in dartFiles) {
      final relative = file.path
          .replaceFirst('${root.path}${Platform.pathSeparator}', '')
          .replaceAll('\\', '/');
      sources[relative] = file.readAsStringSync();
    }

    for (final entry in exceptions.entries) {
      expect(
        sources,
        contains(entry.key),
        reason: 'Stale picker exception: ${entry.key} no longer exists.',
      );
      expect(
        sources[entry.key],
        contains('AppEntityPicker<'),
        reason:
            'Stale picker exception: ${entry.key} no longer uses AppEntityPicker<.',
      );
      expect(entry.value.trim(), isNotEmpty);
    }

    for (final entry in sources.entries) {
      if (!entry.value.contains('AppEntityPicker<')) continue;
      expect(
        exceptions,
        contains(entry.key),
        reason:
            '${entry.key} uses AppEntityPicker< without an exact-path exception and reason.',
      );
    }
  });
}
