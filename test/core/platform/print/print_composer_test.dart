import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Keys implements AppKey {
  title(ar: 'العنوان', en: 'Title');

  const _Keys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'test.$name';
}

void main() {
  final registry = PrintFieldRegistry([
    const PrintFieldDefinition(
      id: 'title',
      group: 'general',
      type: PrintFieldType.text,
      labelKey: _Keys.title,
    ),
    const PrintFieldDefinition(
      id: 'price',
      group: 'general',
      type: PrintFieldType.money,
      labelKey: _Keys.title,
      required: true,
    ),
    const PrintFieldDefinition(
      id: 'barcode',
      group: 'general',
      type: PrintFieldType.barcode,
      labelKey: _Keys.title,
      required: true,
    ),
  ]);

  PrintTemplate template(List<PrintTemplateElement> elements) => PrintTemplate(
    id: 'test',
    name: 'Test',
    kind: PrintTemplateKind.label,
    printerRole: PrinterRole.label,
    widthMm: 50,
    heightMm: 30,
    schemaVersion: 1,
    elements: elements,
  );

  test(
    'missing required field, missing price and missing barcode are explicit',
    () {
      final document = PrintComposer.compose(
        template: template(const [
          PrintTextFieldElement(fieldId: 'title'),
          PrintTextFieldElement(fieldId: 'price'),
          PrintBarcodeElement(
            fieldId: 'barcode',
            symbology: BarcodeSymbology.code128,
          ),
        ]),
        records: [PrintRecord(const {})],
        registry: registry,
      );
      expect(document.issues.map((issue) => issue.reason), [
        PrintCompositionIssueReason.missingPrice,
        PrintCompositionIssueReason.missingBarcode,
      ]);
    },
  );

  test('missing optional field is empty without a composition issue', () {
    final document = PrintComposer.compose(
      template: template(const [PrintTextFieldElement(fieldId: 'title')]),
      records: [PrintRecord(const {})],
      registry: registry,
    );
    expect(document.records.single.elements.single.value, isNull);
    expect(document.issues, isEmpty);
  });

  test('record copies outside the supported range are rejected', () {
    final document = PrintComposer.compose(
      template: template(const [PrintTextFieldElement(fieldId: 'title')]),
      records: [PrintRecord(const {}, copies: LabelLimits.maxCopies + 1)],
      registry: registry,
    );
    expect(document.records, isEmpty);
    expect(document.issues, hasLength(1));
    expect(
      document.issues.single.reason,
      PrintCompositionIssueReason.invalidCopies,
    );
    expect(document.issues.single.recordIndex, 0);
  });

  test('record copies expand consecutively and multiply by option copies', () {
    final document = PrintComposer.compose(
      template: template(const [PrintTextFieldElement(fieldId: 'title')]),
      records: [
        PrintRecord({'title': const PrintTextValue('A')}, copies: 2),
        PrintRecord({'title': const PrintTextValue('B')}),
      ],
      registry: registry,
      options: const PrintCompositionOptions(copies: 2),
    );
    final values = document.records
        .map((record) => (record.elements.single.value as PrintTextValue).value)
        .toList();
    expect(document.records.map((r) => r.sourceIndex), [0, 0, 0, 0, 1, 1]);
    expect(values, ['A', 'A', 'A', 'A', 'B', 'B']);
    expect(document.issues, isEmpty);
  });

  test('missing required barcode is reported once per source record', () {
    final document = PrintComposer.compose(
      template: template(const [
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
        ),
      ]),
      records: [PrintRecord(const {}, copies: 4)],
      registry: registry,
      options: const PrintCompositionOptions(copies: 3),
    );
    expect(document.records, hasLength(12));
    expect(document.issues, hasLength(1));
    expect(document.issues.single.recordIndex, 0);
    expect(
      document.issues.single.reason,
      PrintCompositionIssueReason.missingBarcode,
    );
  });

  test('invalid barcode is reported', () {
    final document = PrintComposer.compose(
      template: template(const [
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.ean13,
        ),
      ]),
      records: [
        PrintRecord({'barcode': const PrintBarcodeValue('bad')}),
      ],
      registry: registry,
    );
    expect(
      document.issues.single.reason,
      PrintCompositionIssueReason.invalidBarcode,
    );
  });

  test('copy limits use LabelLimits', () {
    final document = PrintComposer.compose(
      template: template(const [PrintStaticTextElement('x')]),
      records: [PrintRecord(const {})],
      registry: registry,
      options: const PrintCompositionOptions(copies: LabelLimits.maxCopies + 1),
    );
    expect(
      document.issues.single.reason,
      PrintCompositionIssueReason.invalidCopies,
    );
  });

  test('visibility overrides affect only the composed copy', () {
    final source = template(const [PrintTextFieldElement(fieldId: 'title')]);
    final document = PrintComposer.compose(
      template: source,
      records: [
        PrintRecord({'title': const PrintTextValue('A')}),
      ],
      registry: registry,
      options: const PrintCompositionOptions(visibilityOverrides: {0: false}),
    );
    expect(document.records.single.elements.single.visible, isFalse);
    expect((source.elements.single as PrintTextFieldElement).visible, isTrue);
  });

  test('copy count duplicates composed records without mutating templates', () {
    final source = template(const [PrintStaticTextElement('x')]);
    final document = PrintComposer.compose(
      template: source,
      records: [PrintRecord(const {})],
      registry: registry,
      options: const PrintCompositionOptions(copies: 3),
    );
    expect(document.records, hasLength(3));
    expect(source.elements, hasLength(1));
  });

  test('hidden fields do not produce missing-value issues', () {
    final document = PrintComposer.compose(
      template: template(const [PrintTextFieldElement(fieldId: 'title')]),
      records: [PrintRecord(const {})],
      registry: registry,
      options: const PrintCompositionOptions(visibilityOverrides: {0: false}),
    );
    expect(document.records.single.elements.single.visible, isFalse);
    expect(document.issues, isEmpty);
  });

  test('nested row elements retain their default visibility', () {
    final document = PrintComposer.compose(
      template: template(const [
        PrintTwoColumnRowElement(
          left: PrintTextFieldElement(fieldId: 'title', visible: false),
          right: PrintStaticTextElement('constant'),
        ),
      ]),
      records: [PrintRecord(const {})],
      registry: registry,
    );
    final row = document.records.single.elements.single;
    expect(row.children.first.visible, isFalse);
    expect(row.children.last.visible, isTrue);
    expect(document.issues, isEmpty);
  });

  test('total record limit is enforced', () {
    final document = PrintComposer.compose(
      template: template(const [PrintStaticTextElement('x')]),
      records: List.generate(
        LabelLimits.maxTotal + 1,
        (_) => PrintRecord(const {}),
      ),
      registry: registry,
    );
    expect(
      document.issues.single.reason,
      PrintCompositionIssueReason.tooManyRecords,
    );
  });
}
