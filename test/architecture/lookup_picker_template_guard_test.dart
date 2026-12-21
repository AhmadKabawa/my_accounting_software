import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all features use the shared picker boundary', () {
    final root = Directory('${Directory.current.path}/lib/app/features');
    const templateImplementation =
        'catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
    const coreImplementation =
        'lib/app/core/presentation/widgets/core_entity_picker_field/'
        'core_entity_picker_field.dart';

    final catalog = File('${root.path}/$templateImplementation');
    expect(catalog.existsSync(), isTrue);
    expect(
      catalog.readAsStringSync(),
      contains('CoreEntityPickerField<T>.fromSource('),
      reason: 'The catalog template must use the canonical source boundary.',
    );
    expect(
      File(coreImplementation).readAsStringSync(),
      contains('AppEntityPicker<T>('),
      reason: 'Only the Core façade owns the direct picker call for features.',
    );
    final directCall = RegExp(r'\bAppEntityPicker\s*(?:<[^>]+>)?\s*\(');
    for (final file in root.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      expect(
        directCall.hasMatch(file.readAsStringSync()) ||
            file.readAsStringSync().contains('AppEntityPicker<'),
        isFalse,
        reason: '${file.path} bypasses the shared picker boundary.',
      );
    }
  });
}
