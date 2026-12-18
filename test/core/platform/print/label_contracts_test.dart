import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

void main() {
  test('barcode symbology parses legacy names without case sensitivity', () {
    expect(BarcodeSymbology.tryParse('EAN13'), BarcodeSymbology.ean13);
    expect(BarcodeSymbology.tryParse('upc'), BarcodeSymbology.upcA);
    expect(BarcodeSymbology.tryParse('UPCA'), BarcodeSymbology.upcA);
    expect(BarcodeSymbology.tryParse('Code128'), BarcodeSymbology.code128);
    expect(BarcodeSymbology.tryParse('unknown'), isNull);
  });

  test('barcode validation and SVG generation share one implementation', () {
    expect(BarcodeSymbology.ean13.isValid('5901234123457'), isTrue);
    expect(BarcodeSymbology.ean13.toSvg('bad'), isNull);
    expect(BarcodeSymbology.ean13.toSvg('5901234123457'), contains('<svg'));
  });

  test('media presets distinguish gap, continuous and sheet media', () {
    expect(MediaPresets.label50x30.kind, MediaKind.gap);
    expect(
      MediaPresets.label50x30,
      MediaSpec(kind: MediaKind.gap, widthMm: 50, heightMm: 30),
    );
    expect(MediaPresets.rollCard50x30.kind, MediaKind.continuous);
    expect(MediaPresets.a4Sheet.columns, 2);
    expect(
      PrinterProfiles.escPos480(MediaPresets.rollCard50x30).printableWidthDots,
      480,
    );
  });
}
