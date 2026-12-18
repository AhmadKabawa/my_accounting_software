import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PDF output preserves the rendered page count', (tester) async {
    final template = PrintTemplate(
      id: 'test.pdf',
      name: 'PDF test',
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 100,
      heightMm: 50,
      schemaVersion: 1,
      sheet: const PrintSheetLayout(
        columns: 2,
        rows: 1,
        cellWidthMm: 45,
        cellHeightMm: 40,
        gapXMm: 5,
      ),
      elements: const [PrintStaticTextElement('Label')],
    );
    final document = ComposedDocument(
      template: template,
      records: [
        for (var index = 0; index < 3; index++)
          ComposedRecord([
            ComposedElement(
              templateElement: template.elements.single,
            ),
          ]),
      ],
      issues: const [],
    );
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(document, dpi: 203),
    );
    expect(rendered, isNotNull);
    final renderedDocument = rendered!;
    expect(renderedDocument.pages, hasLength(2));

    final pdf = await tester.runAsync(
      () => PdfPrintDocumentEncoder().encode(renderedDocument),
    );
    expect(pdf, isNotNull);
    final source = String.fromCharCodes(pdf!);
    expect(source, startsWith('%PDF'));
    expect(source, contains('283.464'));
    expect(source, contains('141.732'));
    expect(
      RegExp(r'/Type\s*/Page\b').allMatches(source),
      hasLength(2),
    );
  });

  testWidgets('PDF page format uses derived sheet height', (tester) async {
    final template = PrintTemplate(
      id: 'test.pdf.derived-height',
      name: 'Derived PDF sheet',
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 100,
      heightMm: null,
      schemaVersion: 1,
      sheet: const PrintSheetLayout(
        columns: 2,
        rows: 2,
        cellWidthMm: 45,
        cellHeightMm: 35,
        gapXMm: 5,
        gapYMm: 5,
      ),
      elements: const [PrintStaticTextElement('Label')],
    );
    final document = ComposedDocument(
      template: template,
      records: [
        ComposedRecord([
          ComposedElement(templateElement: template.elements.single),
        ]),
      ],
      issues: const [],
    );
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(document, dpi: 203),
    );
    expect(rendered, isNotNull);
    final pdf = await tester.runAsync(
      () => PdfPrintDocumentEncoder().encode(rendered!),
    );
    expect(pdf, isNotNull);
    final source = String.fromCharCodes(pdf!);
    expect(source, contains('283.464'));
    expect(source, contains('212.598'));
  });


  testWidgets('PDF derives sheet page height when height is omitted', (tester) async {
    const template = PrintTemplate(
      id: 'test.sheet.derived',
      name: 'Derived sheet height',
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 100,
      heightMm: null,
      schemaVersion: 1,
      sheet: PrintSheetLayout(
        columns: 2,
        rows: 1,
        cellWidthMm: 45,
        cellHeightMm: 40,
        gapXMm: 5,
      ),
      elements: [PrintStaticTextElement('Label')],
    );
    final document = ComposedDocument(
      template: template,
      records: [
        ComposedRecord([
          ComposedElement(templateElement: template.elements.single),
        ]),
      ],
      issues: const [],
    );
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(document, dpi: 203),
    );
    expect(rendered, isNotNull);
    final pdf = await tester.runAsync(
      () => PdfPrintDocumentEncoder().encode(rendered!),
    );
    expect(pdf, isNotNull);
    final source = String.fromCharCodes(pdf!);
    expect(source, contains('283.464'));
    expect(source, contains('113.386'));
  });

  testWidgets('ESC/POS image output includes raster commands', (tester) async {
    final template = PrintTemplate(
      id: 'test.escpos',
      name: 'ESC/POS test',
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label,
      widthMm: 50,
      heightMm: 30,
      schemaVersion: 1,
      elements: const [PrintStaticTextElement('Label')],
    );
    final document = ComposedDocument(
      template: template,
      records: [
        ComposedRecord([
          ComposedElement(
            templateElement: template.elements.single,
          ),
        ]),
      ],
      issues: const [],
    );
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(document, dpi: 203),
    );
    expect(rendered, isNotNull);
    final renderedDocument = rendered!;

    final bytes = EscPosImageEncoder().encode(
      renderedDocument,
      settings: const PrinterRoleSettings(
        method: PrinterSendMethod.serial,
      ),
    );
    expect(bytes, isNotEmpty);
    expect(bytes.take(2).toList(), [0x1B, 0x40]);
    expect(bytes, containsAllInOrder([0x1D, 0x76, 0x30, 0x00]));
  });
}
