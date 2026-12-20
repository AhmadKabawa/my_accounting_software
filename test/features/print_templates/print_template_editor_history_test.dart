import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_editor_history.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_editor_field_catalog.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_fields.dart';

PrintTemplate _template({String name = 'Editor test', List<PrintTemplateElement>? elements}) =>
    PrintTemplate(
      id: 'editor.test',
      name: name,
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label,
      widthMm: 50,
      heightMm: 30,
      schemaVersion: 1,
      elements: elements ?? const [],
    );

void main() {
  group('PrintTemplateEditorHistory', () {
    test('undo and redo restore immutable snapshots and dirty baseline', () {
      final initial = _template();
      final history = PrintTemplateEditorHistory(initial);
      history.apply(initial.copyWith(name: 'Changed'));
      expect(history.isDirty, isTrue);
      expect(history.undo(), isTrue);
      expect(history.value, initial);
      expect(history.isDirty, isFalse);
      expect(history.canRedo, isTrue);
      expect(history.redo(), isTrue);
      expect(history.value.name, 'Changed');
      expect(history.isDirty, isTrue);
    });

    test('undoing to the initial payload clears dirty state', () {
      final initial = _template();
      final history = PrintTemplateEditorHistory(initial);
      history.apply(initial.copyWith(widthMm: 55));
      history.apply(history.value.copyWith(heightMm: 35));
      history.undo();
      history.undo();
      expect(history.value, initial);
      expect(history.isDirty, isFalse);
    });

    test('insert duplicate reorder and remove preserve element order', () {
      final history = PrintTemplateEditorHistory(_template());
      const first = PrintStaticTextElement('A');
      const second = PrintStaticTextElement('B');
      history.insert(first);
      history.insert(second);
      history.duplicate(0);
      expect(history.value.elements, [first, first, second]);
      history.move(2, 0);
      expect(history.value.elements, [second, first, first]);
      history.remove(1);
      expect(history.value.elements, [second, first]);
    });

    test('history boundaries and element limit are safe', () {
      final history = PrintTemplateEditorHistory(_template());
      expect(history.undo(), isFalse);
      expect(history.redo(), isFalse);
      final full = _template(elements: List.generate(
        PrintTemplateLimits.maxElements,
        (index) => PrintStaticTextElement('Element $index'),
      ));
      final bounded = PrintTemplateEditorHistory(full);
      bounded.insert(const PrintStaticTextElement('overflow'));
      bounded.duplicate(0);
      expect(bounded.value.elements, hasLength(PrintTemplateLimits.maxElements));
    });

    test('markSaved establishes a new clean baseline', () {
      final history = PrintTemplateEditorHistory(_template());
      history.apply(history.value.copyWith(name: 'Saved'));
      history.markSaved(history.value);
      expect(history.isDirty, isFalse);
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isFalse);
    });
  });

  test('editor field choices match the live product print registry', () {
    expect(
      PrintTemplateEditorFieldCatalog.ids.toSet(),
      ProductPrintFields.registry.definitions.map((field) => field.id).toSet(),
    );
  });

  test('editor field types match the live product print registry', () {
    expect(
      PrintTemplateEditorFieldCatalog.types,
      {
        for (final field in ProductPrintFields.registry.definitions)
          field.id: field.type,
      },
    );
  });
}
