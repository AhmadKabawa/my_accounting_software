import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('removed picker APIs do not return to lib', () {
    final symbolPatterns = [
      RegExp(r'\\bLookupMultiPicker\\b'),
      RegExp(r'\\bLookupSinglePicker\\b'),
      RegExp(r'\\bCategorySelectionPicker\\b'),
      RegExp(r'\\bLookupFilterBar\\b'),
      RegExp(r'\\bAppLookupPicker\\b'),
    ];
    const importPaths = [
      'app_lookup_picker/',
      'lookup_multi_picker.dart',
      'lookup_single_picker.dart',
      'category_selection_picker.dart',
      'lookup_filter_bar.dart',
    ];
    final references = <String>[];
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final pattern in symbolPatterns) {
        if (pattern.hasMatch(source)) {
          references.add('${file.path}: ${pattern.pattern}');
        }
      }
      for (final importPath in importPaths) {
        if (source.contains(importPath)) {
          references.add('${file.path}: $importPath');
        }
      }
    }
    expect(
      references,
      isEmpty,
      reason: 'Removed picker APIs returned: $references',
    );
  });
}
