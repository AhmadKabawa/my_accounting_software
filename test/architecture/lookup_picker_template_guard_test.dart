import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'details use LookupPickerField outside explicitly allowed legacy areas',
    () {
      final root = Directory(
        '${Directory.current.path}/lib/app/features/catalog/products/details',
      );
      final allowed = <String>{
        'basic/presentation/sections/basic_categories_field.dart',
        'basic/presentation/sections/basic_lookup_field.dart',
        'basic/presentation/sections/catalog_placement_block.dart',
        'colors/',
        'sizes/',
        'sheets/',
        'shared/presentation/lookup_picker_field.dart',
        'attributes/',
        'wizard/',
      };

      for (final file
          in root
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart'))) {
        final relative = file.path
            .replaceFirst('${root.path}${Platform.pathSeparator}', '')
            .replaceAll('\\', '/');
        if (allowed.any((prefix) => relative.startsWith(prefix))) continue;
        final source = file.readAsStringSync();
        expect(
          source.contains('AppEntityPicker<'),
          isFalse,
          reason:
              '$relative uses AppEntityPicker directly outside an approved legacy area',
        );
      }
    },
  );
}
