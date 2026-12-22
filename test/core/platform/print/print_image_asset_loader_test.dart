import 'dart:typed_data';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fixtures/print_image_fixtures.dart';

void main() {
  final fixtures = printImageFixtures();
  for (final MapEntry(key: name, value: bytes) in fixtures.entries) {
    test('reads the dimensions of $name', () {
      expect(PrintImageAssetLoader.dimensionsOf(bytes), (width: 13, height: 7));
      expect(
        PrintImageAssetLoader.dimensionsOf(Uint8List.sublistView(bytes, 0, 20)),
        isNull,
      );
    });

    testWidgets('decodes $name through the Flutter codec', (tester) async {
      await tester.runAsync(() async {
        final image = await PrintImageAssetLoader.decode(bytes);
        addTearDown(image.dispose);
        expect(
          (width: image.width, height: image.height),
          (width: 13, height: 7),
        );
      });
    });
  }

  test('reads dimensions from a byte view with a nonzero offset', () {
    final png = fixtures['PNG']!;
    final padded = Uint8List(png.length + 10)..setRange(5, 5 + png.length, png);
    expect(
      PrintImageAssetLoader.dimensionsOf(
        Uint8List.sublistView(padded, 5, 5 + png.length),
      ),
      (width: 13, height: 7),
    );
  });

  test('rejects dimensions beyond the print bounds before decoding', () async {
    final png = Uint8List.fromList(fixtures['PNG']!);
    ByteData.sublistView(
      png,
    ).setUint32(16, PrintTemplateLimits.maxImageDimensionPx + 1);
    await expectLater(
      PrintImageAssetLoader.decode(png),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          'Image dimensions exceed the safe limit.',
        ),
      ),
    );
  });

  test('accepts only safe relative image object keys', () {
    expect(
      PrintImageAssetLoader.isSafeAssetPath('templates/12/logo.png'),
      isTrue,
    );
    expect(PrintImageAssetLoader.isSafeAssetPath('../logo.png'), isFalse);
    expect(PrintImageAssetLoader.isSafeAssetPath('/logo.png'), isFalse);
    expect(
      PrintImageAssetLoader.isSafeAssetPath('https://host/logo.png'),
      isFalse,
    );
    expect(
      PrintImageAssetLoader.isSafeAssetPath(r'templates\logo.png'),
      isFalse,
    );
    expect(
      PrintImageAssetLoader.isSafeAssetPath('templates/logo.svg'),
      isFalse,
    );
  });

  test('rejects SVG and unknown binary formats before decoding', () async {
    await expectLater(
      PrintImageAssetLoader.decode(Uint8List.fromList('<svg/>'.codeUnits)),
      throwsFormatException,
    );
    await expectLater(
      PrintImageAssetLoader.decode(Uint8List.fromList([1, 2, 3, 4])),
      throwsFormatException,
    );
  });

  test(
    'rejects oversized encoded payloads before allocating a decoder',
    () async {
      await expectLater(
        PrintImageAssetLoader.decode(
          Uint8List(PrintTemplateLimits.maxImageBytes + 1),
        ),
        throwsFormatException,
      );
    },
  );
}
