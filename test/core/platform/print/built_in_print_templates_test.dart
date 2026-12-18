import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('A4 sheet exposes the product print contract fields', () {
    final template = BuiltInPrintTemplates.all.singleWhere(
      (item) => item.id == 'builtin.sheet.a4',
    );

    final fieldIds = template.elements.map((element) {
      return switch (element) {
        PrintTextFieldElement() => element.fieldId,
        PrintBarcodeElement() => element.fieldId,
        _ => null,
      };
    }).whereType<String>().toSet();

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
}
