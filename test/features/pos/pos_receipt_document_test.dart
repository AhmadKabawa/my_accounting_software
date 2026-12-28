import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_receipt_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const lines = ['فاتورة / Invoice', 'USD 12.50', 'SYP 100000'];

  for (final width in [58.0, 80.0]) {
    test('receipt at $width mm preserves text and exact barcode', () {
      const number = 'INV-000042';
      final document = composePosReceiptDocument(
        widthMm: width,
        title: 'Receipt',
        lines: lines,
        invoiceNumber: number,
      );
      expect(document.template.widthMm, width);
      expect(document.template.isContinuousReceiptRoll, isTrue);
      expect(document.template.printerRole, PrinterRole.receipt);
      expect(document.issues, isEmpty);
      final elements = document.records.single.elements;
      expect((elements.first.value as PrintTextValue).value, lines.join('\n'));
      final barcode = elements.last.templateElement as PrintBarcodeElement;
      expect(barcode.symbology, BarcodeSymbology.code128);
      expect(barcode.showValue, isTrue);
      expect((elements.last.value as PrintBarcodeValue).value, number);
    });
  }

  test('leading zeros remain part of the barcode payload', () {
    final document = composePosReceiptDocument(
      widthMm: 58,
      title: 'Receipt',
      lines: lines,
      invoiceNumber: '00000042',
    );
    expect(document.issues, isEmpty);
    expect(
      (document.records.single.elements.last.value as PrintBarcodeValue).value,
      '00000042',
    );
  });

  for (final invalid in <String?>[
    null,
    '',
    '  ',
    ' INV42',
    'INV42 ',
    ']C1INV42',
    'فاتورة',
    'INV\n42',
    'INV42\n',
  ]) {
    test('unsupported number $invalid preserves a printable text receipt', () {
      final document = composePosReceiptDocument(
        widthMm: 80,
        title: 'Receipt',
        lines: lines,
        invoiceNumber: invalid,
      );
      expect(document.issues, isEmpty);
      final element = document.records.single.elements.single;
      expect(element.templateElement, isA<PrintTextFieldElement>());
      expect((element.value as PrintTextValue).value, lines.join('\n'));
    });
  }
}
