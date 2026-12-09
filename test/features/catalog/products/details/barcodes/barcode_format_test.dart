import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';

void main() {
  test('symbology is detected from the value', () {
    expect(BarcodeFormat.detectType('4006381333931'), 'EAN13');
    expect(BarcodeFormat.detectType('036000291452'), 'UPC');
    expect(BarcodeFormat.detectType('12345670'), 'EAN8');
    expect(BarcodeFormat.detectType('AB-123'), 'CODE128');
    expect(BarcodeFormat.detectType('123456789'), 'CODE128');
    expect(BarcodeFormat.detectType(' 4006381333931 '), 'EAN13');
  });

  test('GS1 check digit is verified for EAN13, UPC and EAN8', () {
    expect(BarcodeFormat.hasValidCheckDigit('4006381333931'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('4006381333932'), isFalse);
    expect(BarcodeFormat.hasValidCheckDigit('036000291452'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('036000291453'), isFalse);
    expect(BarcodeFormat.hasValidCheckDigit('12345670'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('12345671'), isFalse);
  });

  test('values without a check digit always pass', () {
    expect(BarcodeFormat.hasValidCheckDigit('AB-123'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('123456789'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit(''), isTrue);
  });
}
