import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';

void main() {
  test('detects all supported symbologies', () {
    expect(BarcodeFormat.detectType('4006381333931'), BarcodeFormat.ean13);
    expect(BarcodeFormat.detectType('036000291452'), BarcodeFormat.upc);
    expect(BarcodeFormat.detectType('96385074'), BarcodeFormat.ean8);
    expect(BarcodeFormat.detectType('04210007'), BarcodeFormat.upce);
    expect(BarcodeFormat.detectType('10012345000017'), BarcodeFormat.itf14);
    expect(BarcodeFormat.detectType('ABC-123'), BarcodeFormat.code39);
    expect(BarcodeFormat.detectType('ab-123'), BarcodeFormat.code128);
    expect(BarcodeFormat.detectType('123456789'), BarcodeFormat.code128);
    expect(BarcodeFormat.detectType('4006381333932'), BarcodeFormat.ean13);
    expect(BarcodeFormat.detectType('036000291453'), BarcodeFormat.upc);
    expect(BarcodeFormat.detectType('10012345000018'), BarcodeFormat.itf14);
    expect(BarcodeFormat.detectType(' 4006381333931 '), BarcodeFormat.ean13);
  });

  test('validates GS1 check digits only for GTIN symbologies', () {
    expect(BarcodeFormat.hasValidCheckDigit('4006381333931'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('4006381333932'), isFalse);
    expect(BarcodeFormat.hasValidCheckDigit('036000291452'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('036000291453'), isFalse);
    expect(BarcodeFormat.hasValidCheckDigit('96385074'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('96385075'), isFalse);
    expect(BarcodeFormat.hasValidCheckDigit('10012345000017'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('10012345000018'), isFalse);
    expect(BarcodeFormat.hasValidCheckDigit('04210007'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('04210008'), isFalse);
    expect(
      BarcodeFormat.hasValidCheckDigit(
        'ABC-123',
        barcodeType: BarcodeFormat.code39,
      ),
      isTrue,
    );
    expect(
      BarcodeFormat.hasValidCheckDigit(
        'abc-123',
        barcodeType: BarcodeFormat.code39,
      ),
      isFalse,
    );
    expect(
      BarcodeFormat.hasValidCheckDigit(
        'bad value!',
        barcodeType: BarcodeFormat.code128,
      ),
      isFalse,
    );
    expect(BarcodeFormat.normalize('4006381333931\r\n'), '4006381333931');
  });

  test('CODE128 and CODE39 never require a check digit', () {
    expect(
      BarcodeFormat.hasValidCheckDigit(
        '1234567890123',
        barcodeType: BarcodeFormat.code128,
      ),
      isTrue,
    );
    expect(
      BarcodeFormat.hasValidCheckDigit(
        '12345678',
        barcodeType: BarcodeFormat.code39,
      ),
      isTrue,
    );
    expect(BarcodeFormat.hasValidCheckDigit('ABC-123'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit('ab-123'), isTrue);
    expect(BarcodeFormat.hasValidCheckDigit(''), isFalse);
  });
}
