import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowedImporters = [
  'lib/app/core/platform/print/',
  'lib/app/core/di/',
];

final _internalPrintImport = RegExp(
  r'''^\s*(?:import|export)\s+['"][^'"]*/print/(?:adapters|template|storage)/''',
  multiLine: true,
);

Set<String> printInternalImportViolations(Map<String, String> sources) {
  final violations = <String>{};
  for (final entry in sources.entries) {
    if (_allowedImporters.any(entry.key.startsWith)) continue;
    for (final match in _internalPrintImport.allMatches(entry.value)) {
      final line = entry.value.substring(0, match.start).split('\n').length;
      violations.add(entry.key + ':' + line.toString());
    }
  }
  return violations;
}

void main() {
  test('only print Core and Core DI import internal print modules', () {
    final sources = {
      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')))
        file.path.replaceAll(String.fromCharCode(92), '/'): file.readAsStringSync(),
    };
    expect(
      printInternalImportViolations(sources),
      isEmpty,
      reason: 'Features must import the public print.dart contract only.',
    );
  });

  test('feature imports of template internals are detected', () {
    expect(
      printInternalImportViolations({
        'lib/app/features/catalog/print_button.dart': '''
import 'package:accounting_software/app/core/platform/print/template/print_template.dart';
''',
      }),
      {'lib/app/features/catalog/print_button.dart:1'},
    );
  });

  test('Core print modules may import one another', () {
    expect(
      printInternalImportViolations({
        'lib/app/core/platform/print/application/example.dart': '''
import 'package:accounting_software/app/core/platform/print/storage/local_print_template_cache.dart';
''',
      }),
      isEmpty,
    );
  });
}