import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('first sheet preserves the two-column A4 price card geometry', () {
    final template = BuiltInPrintTemplates.all.firstWhere(
      (t) => t.kind == PrintTemplateKind.sheet,
    );
    expect(template.resolvedHeightMm, 297);
    expect(template.widthMm, 210);
    expect(
      template.margins,
      const PrintMargins(topMm: 5, bottomMm: 5, leftMm: 5, rightMm: 5),
    );
    expect(
      template.sheet,
      const PrintSheetLayout(
        columns: 2,
        rows: 7,
        cellWidthMm: 99,
        cellHeightMm: 35,
        gapXMm: 2,
        gapYMm: 2,
        paddingMm: 3,
      ),
    );
  });
  test('A4 sheet exposes the product print contract fields', () {
    final template = BuiltInPrintTemplates.all.singleWhere(
      (item) => item.id == 'builtin.sheet.a4',
    );

    final fieldIds = template.elements
        .map((element) {
          return switch (element) {
            PrintTextFieldElement() => element.fieldId,
            PrintBarcodeElement() => element.fieldId,
            _ => null,
          };
        })
        .whereType<String>()
        .toSet();

    expect(
      fieldIds,
      containsAll({
        'productName',
        'color',
        'size',
        'sku',
        'barcode',
        'price',
        'priceAll',
      }),
    );
    expect(template.sheet?.columns, 3);
    expect(template.sheet?.rows, 8);
  });
  test('calibration built-in remains read-only in the built-in collection', () {
    final template = BuiltInPrintTemplates.all.singleWhere(
      (item) => item.id == 'builtin.calibration.print',
    );

    expect(
      () => BuiltInPrintTemplates.all.add(template),
      throwsUnsupportedError,
    );
    expect(template.id, 'builtin.calibration.print');
  });

  testWidgets('calibration built-in renders ruler, language and barcode samples', (
    tester,
  ) async {
    final template = BuiltInPrintTemplates.all.singleWhere(
      (item) => item.id == 'builtin.calibration.print',
    );
    final barcodes = <String, String>{
      'calibrationBarcodeShort': '12345',
      'calibrationBarcodeMedium': 'ABC1234567',
      'calibrationBarcodeLong': '12345678901234567890',
    };
    final record = ComposedRecord([
      for (final element in template.elements)
        ComposedElement(
          templateElement: element,
          value: element is PrintBarcodeElement
              ? PrintBarcodeValue(barcodes[element.fieldId]!)
              : null,
        ),
    ]);
    final rendered = await tester.runAsync(
      () => PrintTemplateRenderer().render(
        ComposedDocument(
          template: template,
          records: [record],
          issues: const [],
        ),
        dpi: 72,
      ),
    );

    expect(template.widthMm, 100);
    expect(template.heightMm, 150);
    expect(template.elements.whereType<PrintBarcodeElement>(), hasLength(3));
    final staticText = template.elements
        .whereType<PrintStaticTextElement>()
        .map((item) => item.text)
        .join(' ');
    expect(staticText, contains('X ruler'));
    expect(staticText, contains('Y ruler'));
    expect(staticText, contains('50 × 30 mm'));
    expect(staticText, contains('70 × 50 mm'));
    expect(staticText, contains('اختبار الطباعة العربية'));
    expect(staticText, contains('67890'));
    expect(rendered, isNotNull);
    expect(rendered!.pages, hasLength(1));
    expect(rendered.pages.single.widthPx, 284);
    expect(rendered.pages.single.heightPx, 426);
    expect(rendered.hasBlockingIssues, isFalse);
  });
}
