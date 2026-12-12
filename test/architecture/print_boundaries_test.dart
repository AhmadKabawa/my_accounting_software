import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowedImporters = [
  'lib/app/core/platform/print/',
  'lib/app/core/di/',
];

final _adapterImport = RegExp(
  r'''^\s*(?:import|export)\s+['"][^'"]*/print/adapters/''',
  multiLine: true,
);

Set<String> printAdapterImportViolations(Map<String, String> sources) {
  final violations = <String>{};
  for (final entry in sources.entries) {
    if (_allowedImporters.any(entry.key.startsWith)) continue;
    for (final match in _adapterImport.allMatches(entry.value)) {
      final line = entry.value.substring(0, match.start).split('\n').length;
      violations.add('${entry.key}:$line');
    }
  }
  return violations;
}

void main() {
  test('only the print platform layer and Core DI import concrete adapters', () {
    final sources = {
      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')))
        file.path.replaceAll(String.fromCharCode(92), '/'): file.readAsStringSync(),
    };

    expect(
      printAdapterImportViolations(sources),
      isEmpty,
      reason: 'Features and other layers must depend on print contracts only.',
    );
  });

  test('the boundary rule detects a feature importing an adapter', () {
    expect(
      printAdapterImportViolations({
        'lib/app/features/catalog/print_button.dart': '''
import 'package:accounting_software/app/core/platform/print/adapters/web_print_service.dart';
''',
      }),
      {'lib/app/features/catalog/print_button.dart:1'},
    );
  });

  test('Core print adapters are allowed to import one another', () {
    expect(
      printAdapterImportViolations({
        'lib/app/core/platform/print/adapters/factory.dart': '''
import 'package:accounting_software/app/core/platform/print/adapters/web_print_service.dart';
''',
      }),
      isEmpty,
    );
  });
}
