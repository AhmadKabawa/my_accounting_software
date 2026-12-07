import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'legacy Basic* lookup wrappers have no consumers outside declarations',
    () {
      const symbols = [
        'BasicLookupField',
        'BasicBrandField',
        'BasicProductTypeField',
      ];
      const declarationFiles = {
        'basic_lookup_field.dart',
        'basic_brand_field.dart',
        'basic_product_type_field.dart',
      };
      const excludedDocs = {'ENTITY_PICKER_TEMPLATE_REPORT.md'};
      const roots = ['lib', 'test', 'docs', 'exports'];
      final references = <String>[];

      for (final root in roots) {
        final directory = Directory(
          Directory.current.path + Platform.pathSeparator + root,
        );
        if (!directory.existsSync()) continue;

        final files = directory.listSync(recursive: true).whereType<File>();
        for (final file in files) {
          final isDart = file.path.endsWith('.dart');
          final isMarkdown = file.path.endsWith('.md');
          if (!isDart && !isMarkdown) continue;

          final name = file.uri.pathSegments.last;
          if (declarationFiles.contains(name) || excludedDocs.contains(name)) {
            continue;
          }
          if (name == 'legacy_lookup_wrapper_usage_test.dart') continue;

          final source = file.readAsStringSync();
          for (final symbol in symbols) {
            if (source.contains(symbol)) {
              references.add(file.path + ': ' + symbol);
            }
          }
        }
      }

      expect(references, isEmpty);
    },
  );
}
