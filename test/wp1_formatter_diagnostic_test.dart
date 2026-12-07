import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('temporary WP1 formatter diagnostic', () async {
    const paths = [
      'lib/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart',
      'test/app/quick_create/app_quick_create_launcher_test.dart',
      'test/core/presentation/widgets/app_entity_picker_test.dart',
      'test/features/catalog/products/data/datasources/catalog_lookup_remote_data_source_test.dart',
      'test/features/catalog/products/details/pickers/lookup_picker_cubit_test.dart',
      'test/features/catalog/products/details/shared/presentation/lookup_filter_presets_test.dart',
      'test/features/catalog/products/details/shared/presentation/lookup_picker_field_test.dart',
      'test/features/catalog/products/details/shared/presentation/lookup_single_picker_field_test.dart',
    ];

    for (final path in paths) {
      final result = await Process.run('dart', [
        'format',
        '--output=show',
        path,
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      print('WP1_FORMAT_BEGIN:$path');
      print(result.stdout);
      print('WP1_FORMAT_END:$path');
    }
  });
}
