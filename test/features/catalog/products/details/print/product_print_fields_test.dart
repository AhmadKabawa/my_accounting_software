import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_fields.dart';

void main() {
  final image = const PrintImageElement(
    assetPath: 'templates/product/logo.png',
    heightMm: 8,
  );
  final template = PrintTemplate(
    id: 'product-label',
    name: 'Product label',
    kind: PrintTemplateKind.label,
    printerRole: PrinterRole.label,
    widthMm: 50,
    heightMm: 30,
    schemaVersion: 1,
    elements: [
      image,
      const PrintTextFieldElement(fieldId: 'productName'),
    ],
  );

  test('image elements do not create product field selections', () {
    expect(ProductPrintFields.selectedFields(template), {'productName'});
  });

  test('job-specific filtering preserves image elements', () {
    final result = ProductPrintFields.forJob(
      template,
      {'productName'},
      prices: true,
      multiplePrices: false,
    );
    expect(result.elements.whereType<PrintImageElement>(), [image]);
    expect(
      result.elements.whereType<PrintTextFieldElement>().map(
        (item) => item.fieldId,
      ),
      ['productName'],
    );
  });
  test('multi-price replaces the single price inside its row', () {
    const price = PrintTextFieldElement(fieldId: 'price', bold: true);
    const sku = PrintTextFieldElement(fieldId: 'sku');
    final source = template.copyWith(
      elements: const [
        PrintTextFieldElement(fieldId: 'priceAll'),
        PrintTwoColumnRowElement(left: sku, right: price),
      ],
    );
    final job = ProductPrintFields.forJob(
      source,
      {'sku', 'price', 'priceAll'},
      prices: true,
      multiplePrices: true,
    );
    final row = job.elements.single as PrintTwoColumnRowElement;
    expect(row.left, sku);
    expect(
      row.right,
      const PrintTextFieldElement(fieldId: 'priceAll', bold: true),
    );
  });

  testWidgets(
    'calibration template composes registered barcode field end to end',
    (tester) async {
      final calibration = BuiltInPrintTemplates.all.singleWhere(
        (item) => item.id == 'builtin.calibration.print',
      );
      expect(ProductPrintFields.selectedFields(calibration), {'barcode'});

      final composed = PrintComposer.compose(
        template: calibration,
        records: [
          PrintRecord({'barcode': const PrintBarcodeValue('ABC1234567')}),
        ],
        registry: ProductPrintFields.registry,
      );
      expect(composed.issues, isEmpty);
      expect(composed.records, hasLength(1));
      final composedBarcodes = composed.records.single.elements
          .where((element) => element.templateElement is PrintBarcodeElement)
          .map((element) => element.value)
          .toList();
      expect(composedBarcodes, hasLength(3));
      expect(
        composedBarcodes.every(
          (value) => value is PrintBarcodeValue && value.value == 'ABC1234567',
        ),
        isTrue,
      );

      final rendered = await tester.runAsync(
        () => PrintTemplateRenderer().render(composed, dpi: 203),
      );
      expect(rendered, isNotNull);
      expect(rendered!.pages, hasLength(1));
      expect(rendered.hasBlockingIssues, isFalse);
    },
  );
}
