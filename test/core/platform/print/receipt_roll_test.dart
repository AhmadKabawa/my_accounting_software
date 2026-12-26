import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

PrintTemplate _template(PrinterRole role) => PrintTemplate(
  id: 'receipt-roll-test',
  name: 'Receipt roll',
  kind: PrintTemplateKind.label,
  printerRole: role,
  widthMm: 58,
  heightMm: null,
  schemaVersion: 1,
  margins: const PrintMargins(
    topMm: 3,
    bottomMm: 3,
    leftMm: 3,
    rightMm: 3,
  ),
  elements: const [
    PrintStaticTextElement('Receipt'),
    PrintTextFieldElement(fieldId: 'lines', fontSizePt: 9),
  ],
);

ComposedDocument _receipt(int count, {PrinterRole role = PrinterRole.receipt}) {
  final template = _template(role);
  return ComposedDocument(
    template: template,
    records: [
      ComposedRecord([
        ComposedElement(templateElement: template.elements.first),
        ComposedElement(
          templateElement: template.elements.last,
          value: PrintTextValue(
            List.generate(count, (index) => 'Item ${index + 1}').join('\n'),
          ),
        ),
      ]),
    ],
    issues: const [],
  );
}

void main() {
  testWidgets('58mm roll grows for every receipt line in a single page',
      (tester) async {
    final renderer = PrintTemplateRenderer();
    final short = await tester.runAsync(
      () => renderer.render(_receipt(2), dpi: 203),
    );
    final long = await tester.runAsync(
      () => renderer.render(_receipt(60), dpi: 203),
    );
    expect(short, isNotNull);
    expect(long, isNotNull);
    expect(short!.pages, hasLength(1));
    expect(long!.pages, hasLength(1));
    expect(long.issues.where((issue) => issue.blocking), isEmpty);
    expect(long.pages.single.widthPx, 464);
    expect(long.pages.single.heightPx, greaterThan(short.pages.single.heightPx));
    expect(long.pages.single.heightPx, greaterThan(130 * 203 / 25.4));
    final pdf = await tester.runAsync(() => PdfPrintDocumentEncoder().encode(long));
    expect(pdf, isNotEmpty);
  });

  testWidgets('heightless ordinary labels remain invalid', (tester) async {
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        _receipt(2, role: PrinterRole.label),
        dpi: 203,
      ),
    );
    expect(rendered, isNotNull);
    expect(rendered!.pages, isEmpty);
    expect(rendered.issues.any((issue) => issue.blocking), isTrue);
  });
}
