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
  test('all finance master-data editors use EntityEditor', () {
    const root = 'lib/app/features/finance/';
    for (final file in [
      'banks/presentation/dialogs/bank_editor.dart',
      'banks/presentation/dialogs/bank_account_editor.dart',
      'cashboxes/presentation/dialogs/cashbox_editor.dart',
      'cashboxes/presentation/dialogs/cashbox_currency_editor.dart',
      'financial_accounts/presentation/dialogs/financial_account_editor.dart',
      'categories_reasons/presentation/dialogs/finance_master_editor.dart',
    ]) {
      final source = File('$root$file').readAsStringSync();
      expect(source, contains('EntityEditor('), reason: file);
      expect(source, isNot(contains('AppFormDialog(')), reason: file);
    }
  });
}
