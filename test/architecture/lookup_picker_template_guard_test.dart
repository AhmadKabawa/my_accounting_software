import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'direct AppEntityPicker usage is limited to the shared template and one '
    'documented size-lookup blocker',
    () {
      final root = Directory(
        '${Directory.current.path}/lib/app/features/catalog/products/details',
      );
      const templateImplementation =
          'shared/presentation/lookup_picker_field.dart';
      const sizeLookupException = 'sizes_lookup_kinds_missing';
      const sizeLookupExceptionReason =
          'CatalogLookupKind currently has no sizeGroups/sizes kinds. '
          'Adding them requires changing products/domain/entities/catalog_lookup.dart, '
          'which is outside this stream ownership. Both size fields remain real '
          'selection controls and must not be replaced with display-only widgets.';
      const sizeLookupExceptionPaths = <String>{
        'sizes/presentation/sections/sizes_group_picker.dart',
        'sizes/presentation/sections/sizes_selected_group_card.dart',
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

      expect(sources, contains(templateImplementation));
      expect(
        sources[templateImplementation],
        contains('AppEntityPicker<'),
        reason: 'The shared template must own the direct Core picker call.',
      );

      for (final path in sizeLookupExceptionPaths) {
        expect(sources, contains(path), reason: sizeLookupException);
        expect(
          sources[path],
          contains('AppEntityPicker<'),
          reason: 'The named size exception is stale: $path',
        );
      }
      expect(sizeLookupException.trim(), isNotEmpty);
      expect(sizeLookupExceptionReason.trim(), isNotEmpty);

      for (final entry in sources.entries) {
        if (!entry.value.contains('AppEntityPicker<')) continue;
        if (entry.key == templateImplementation) continue;
        expect(
          sizeLookupExceptionPaths,
          contains(entry.key),
          reason:
              '${entry.key} uses AppEntityPicker< outside the shared template '
              'and the single documented size-lookup blocker.',
        );
      }
    },
  );
}
