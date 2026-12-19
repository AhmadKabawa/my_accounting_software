import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('direct AppEntityPicker usage is owned only by the catalog template', () {
    final root = Directory('${Directory.current.path}/lib/app/features');
    const templateImplementation =
        'catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';

    final dartFiles = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    final sources = <String, String>{};
    for (final file in dartFiles) {
      final relative = file.path
          .replaceFirst('${root.path}${Platform.pathSeparator}', '')
          .replaceAll(Platform.pathSeparator, '/');
      sources[relative] = file.readAsStringSync();
    }

    expect(sources, contains(templateImplementation));
    expect(
      sources[templateImplementation],
      contains('AppEntityPicker<'),
      reason:
          'The catalog-level template must own the direct Core picker call.',
    );

    for (final entry in sources.entries) {
      if (!entry.value.contains('AppEntityPicker<')) continue;
      expect(
        entry.key,
        templateImplementation,
        reason:
            '${entry.key} uses AppEntityPicker< outside the catalog-level template.',
      );
    }
  });
}
