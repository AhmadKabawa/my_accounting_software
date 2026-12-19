import 'dart:typed_data';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts only safe relative image object keys', () {
    expect(PrintImageAssetLoader.isSafeAssetPath('templates/12/logo.png'), isTrue);
    expect(PrintImageAssetLoader.isSafeAssetPath('../logo.png'), isFalse);
    expect(PrintImageAssetLoader.isSafeAssetPath('/logo.png'), isFalse);
    expect(PrintImageAssetLoader.isSafeAssetPath('https://host/logo.png'), isFalse);
    expect(PrintImageAssetLoader.isSafeAssetPath(r'templates\logo.png'), isFalse);
    expect(PrintImageAssetLoader.isSafeAssetPath('templates/logo.svg'), isFalse);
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

  test('rejects oversized encoded payloads before allocating a decoder', () async {
    await expectLater(
      PrintImageAssetLoader.decode(
        Uint8List(PrintTemplateLimits.maxImageBytes + 1),
      ),
      throwsFormatException,
    );
  });
}
