import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _featureRoot = 'lib/app/features/';
const _forbidden = 'core/platform/scan/adapters/';

bool _isForbiddenImport(String line) {
  final trimmed = line.trimLeft();
  return (trimmed.startsWith('import ') || trimmed.startsWith('export ')) &&
      line.contains(_forbidden);
}

void main() {
  test('features never import concrete scan adapters', () {
    final violations = <String>[];
    for (final file
        in Directory(_featureRoot)
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart'))) {
      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index++) {
        final line = lines[index];
        if (line.trimLeft().startsWith('//')) continue;
        if (_isForbiddenImport(line)) {
          violations.add('${file.path}:${index + 1}: ${line.trim()}');
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('boundary detector catches a representative forbidden import', () {
    const source =
        "import 'package:accounting_software/app/core/platform/scan/adapters/keyboard_only_scan_service.dart';";
    expect(_isForbiddenImport(source), isTrue);
  });
}
