import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CRUD and reference editors delegate lifecycle to EntityEditor', () {
    const base = 'lib/app/core/presentation/widgets/';
    final adapter = File(
      '${base}crud_editor/crud_editor_dialog.dart',
    ).readAsStringSync();
    expect(adapter, contains('EntityEditor('));
    expect(adapter, isNot(contains('AppFormDialog(')));
    for (final entry in {
      'brands': 'brand',
      'colors': 'color',
    }.entries) {
      final editor = File(
        'lib/app/features/catalog/${entry.key}/presentation/dialogs/'
        '${entry.value}_editor_dialog.dart',
      ).readAsStringSync();
      expect(editor, contains('CrudEditorDialog<'));
      expect(editor, isNot(contains('AppFormDialog(')));
    }
  });
}
