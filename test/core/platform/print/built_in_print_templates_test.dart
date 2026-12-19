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
}
