import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/scan/scan_input_normalizer.dart';

void main() {
  group('ScanInputNormalizer', () {
    test('removes control and zero-width characters', () {
      expect(
        ScanInputNormalizer.normalize(' 12\u0000\u200B34\u001F '),
        '1234',
      );
    });

    test('removes direction marks and isolates', () {
      expect(
        ScanInputNormalizer.normalize('\u200E12\u202A34\u202C\u206612\u2069'),
        '123412',
      );
    });

    test('converts Arabic-Indic and Persian digits to ASCII', () {
      expect(ScanInputNormalizer.normalize('١٢٣٤٥٦٧٨٩٠'), '1234567890');
      expect(ScanInputNormalizer.normalize('۱۲۳۴۵۶۷۸۹۰'), '1234567890');
    });

    test('removes AIM symbology prefix', () {
      expect(ScanInputNormalizer.normalize(']C1012345678905'), '012345678905');
    });

    test('trims and returns empty for whitespace or controls', () {
      expect(ScanInputNormalizer.normalize('  \t\n '), isEmpty);
      expect(ScanInputNormalizer.normalize('\u200F\uFEFF'), isEmpty);
    });
  });
}
