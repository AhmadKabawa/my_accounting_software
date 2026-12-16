import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_spec.dart';

void main() {
  test('maps valid barcode values and keeps machine text LTR', () {
    final spec = BarcodeLabelSpec.from(
      const BarcodeLabel(
        barcode: '4006381333931',
        barcodeType: 'EAN13',
        sku: 'SKU-01',
        productName: 'قميص',
        colorName: 'أزرق',
        sizeName: 'M',
      ),
    );

    expect(spec, isNotNull);
    final elements = spec!.elements;
    expect(elements.whereType<LabelText>().map((e) => e.text),
        containsAll(['قميص', 'SKU-01', 'أزرق / M']));
    expect(elements.whereType<LabelText>().first.direction, LabelTextDirection.rtl);
    expect(elements.whereType<LabelText>().firstWhere((e) => e.text == 'SKU-01').direction,
        LabelTextDirection.ltr);
    expect(elements.whereType<LabelBarcode>().single.value, '4006381333931');
  });

  test('rejects invalid and unsupported barcode data', () {
    expect(
      BarcodeLabelSpec.from(const BarcodeLabel(
        barcode: 'not-valid',
        barcodeType: 'EAN13',
        sku: 'SKU-02',
      )),
      isNull,
    );
    expect(
      BarcodeLabelSpec.from(const BarcodeLabel(
        barcode: '123',
        barcodeType: 'UNKNOWN',
        sku: 'SKU-03',
      )),
      isNull,
    );
  });
}
