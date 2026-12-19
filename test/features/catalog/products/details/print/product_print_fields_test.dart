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
      result.elements.whereType<PrintTextFieldElement>().map((item) => item.fieldId),
      ['productName'],
    );
  });
}
