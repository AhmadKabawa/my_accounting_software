import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'architecture_limits.dart';
import 'docs_size_baseline.dart';

void main() {
  test('new live Markdown stays within the guidance limit', () {
    final oversized = <String, int>{};
    for (final file in Directory('docs')
        .listSync(recursive: true)
        .whereType<File>()) {
      final path = file.path.replaceAll('\\', '/');
      if (!path.endsWith('.md') || path.startsWith('docs/archive/')) {
        continue;
      }
      final count = file.readAsLinesSync().length;
      if (count >= maxGuidanceLinesExclusive) oversized[path] = count;
    }
    for (final entry in oversized.entries) {
      final original = existingOversizedDocs[entry.key];
      expect(original, isNotNull, reason: 'Split new oversized doc: ${entry.key}');
      expect(entry.value, lessThanOrEqualTo(original!),
          reason: 'Do not grow oversized doc: ${entry.key}');
    }
    expect(
      oversized.keys.toSet(),
      existingOversizedDocs.keys.toSet(),
      reason: 'Remove retired oversized-document entries after splitting.',
    );
  });
}
