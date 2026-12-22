import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowedImporters = ['lib/app/core/platform/print/', 'lib/app/core/di/'];

final _internalPrintImport = RegExp(
  r'''^\s*(?:import|export)\s+['"][^'"]*/print/(?:adapters|template|storage|render|transport|encoding|compose|device|fields)/''',
  multiLine: true,
);

Set<String> printInternalImportViolations(Map<String, String> sources) {
  final violations = <String>{};
  for (final entry in sources.entries) {
    if (_allowedImporters.any(entry.key.startsWith)) continue;
    for (final match in _internalPrintImport.allMatches(entry.value)) {
      final line = entry.value.substring(0, match.start).split('\n').length;
      violations.add('${entry.key}:$line');
    }
  }
  return violations;
}

void main() {
  test('retired label pipeline is not exported or registered', () {
    const root = 'lib/app/core/platform/print';
    final sources = [
      for (final name in ['print.dart', 'print_di.dart'])
        File('$root/$name').readAsStringSync(),
    ].join();
    for (final legacy in [
      'PrintLabelsUseCase',
      'BrowserPrintTransport',
      'label_batch.dart',
      'label_encoder.dart',
      'browser_print_transport.dart',
    ]) {
      expect(sources, isNot(contains(legacy)));
    }
    expect(sources, contains('escpos_raster_packer.dart'));
  });
  late Map<String, String> sources;
  setUpAll(() {
    sources = {
      for (final file
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart')))
        file.path.replaceAll(String.fromCharCode(92), '/'): file
            .readAsStringSync(),
    };
  });

  test('lib avoids ImageDescriptor because its dimensions fail on web', () {
    final descriptor = RegExp(r'\bImageDescriptor\b');
    final violations = [
      for (final MapEntry(key: path, value: source) in sources.entries)
        if (descriptor.hasMatch(source)) path,
    ];
    expect(violations, isEmpty);
  });

  test('only print Core and Core DI import internal print modules', () {
    expect(
      printInternalImportViolations(sources),
      isEmpty,
      reason: 'Features must import the public print.dart contract only.',
    );
  });

  test('feature imports of private print modules are detected', () {
    expect(
      printInternalImportViolations({
        'lib/app/features/catalog/print_button.dart': '''
import 'package:accounting_software/app/core/platform/print/template/print_template.dart';
''',
      }),
      {'lib/app/features/catalog/print_button.dart:1'},
    );
  });

  test('feature imports of renderer and transport internals are detected', () {
    expect(
      printInternalImportViolations({
        'lib/app/features/catalog/preview.dart': '''
import 'package:accounting_software/app/core/platform/print/render/print_template_renderer.dart';
import 'package:accounting_software/app/core/platform/print/transport/system_print_transport.dart';
''',
      }),
      {
        'lib/app/features/catalog/preview.dart:1',
        'lib/app/features/catalog/preview.dart:2',
      },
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
