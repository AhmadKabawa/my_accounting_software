import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/color_code_generator.dart';

void main() {
  group('generateColorCode', () {
    test('includes a stable family prefix and the complete canonical HEX', () {
      expect(generateColorCode('#FF0000'), 'RED-FF0000');
      expect(generateColorCode('#00BFFF'), 'CYN-00BFFF');
      expect(generateColorCode('#663300'), 'BRN-663300');
    });

    test('normalizes shorthand, case and opaque alpha to one code', () {
      expect(generateColorCode('#f00'), 'RED-FF0000');
      expect(generateColorCode('ff0000'), 'RED-FF0000');
      expect(generateColorCode('#FF0000FF'), 'RED-FF0000');
    });

    test(
      'preserves meaningful alpha and distinguishes different HEX values',
      () {
        expect(generateColorCode('#FF000080'), 'RED-FF000080');
        expect(generateColorCode('#FF0001'), 'RED-FF0001');
        expect(
          generateColorCode('#FF0000'),
          isNot(generateColorCode('#FF0001')),
        );
      },
    );

    test('does not invent a client code for missing or malformed HEX', () {
      expect(generateColorCode(null), isNull);
      expect(generateColorCode(''), isNull);
      expect(generateColorCode('#12'), isNull);
    });
  });
}
