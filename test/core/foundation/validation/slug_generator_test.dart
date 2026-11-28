import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/validation/slug_generator.dart';

void main() {
  group('SlugGenerator.generate', () {
    test('transliterates Arabic names into a valid ASCII slug', () {
      expect(SlugGenerator.generate('قميص رجالي'), 'qmys-rjaly');
    });

    test('normalizes English text and punctuation', () {
      expect(SlugGenerator.generate('  Nike Air-Max 2! '), 'nike-air-max-2');
    });

    test('uses a short fallback when no usable characters remain', () {
      expect(
        SlugGenerator.generate('   ', fallbackSuffix: () => 'a1b2c3'),
        'item-a1b2c3',
      );
    });

    test('always returns the documented slug format', () {
      final result = SlugGenerator.generate('أزياء 2026');
      expect(
        RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$').hasMatch(result),
        isTrue,
      );
    });
  });
}
