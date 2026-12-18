import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('removed picker APIs do not return to lib', () {
    const symbols = [
      'LookupMultiPicker',
      'LookupSinglePicker',
      'CategorySelectionPicker',
      'LookupFilterBar',
      'AppLookupPicker',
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
      for (final symbol in symbols) {
        if (source.contains(symbol)) {
          references.add('${file.path}: $symbol');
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
