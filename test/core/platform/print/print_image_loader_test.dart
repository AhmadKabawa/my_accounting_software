import 'dart:typed_data';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rejects traversal before making a network request', () async {
    var requested = false;
    final loader = PrintImageLoader(
      baseUrl: 'https://example.supabase.co',
      readBytes: (_) async {
        requested = true;
        return Uint8List(0);
      },
    );
    await expectLater(
      loader.load('../outside.png'),
      throwsA(isA<PrintImageLoadException>().having(
        (error) => error.error,
        'error',
        PrintImageLoadError.invalidPath,
      )),
    );
    expect(requested, isFalse);
  });

  test('rejects payloads larger than the storage contract', () async {
    final loader = PrintImageLoader(
      baseUrl: 'https://example.supabase.co',
      readBytes: (_) async => Uint8List(PrintTemplateLimits.maxImageBytes + 1),
    );
    await expectLater(
      loader.load('templates/large.png'),
      throwsA(isA<PrintImageLoadException>().having(
        (error) => error.error,
        'error',
        PrintImageLoadError.tooLarge,
      )),
    );
  });

  test('rejects SVG content based on bytes rather than file extension', () async {
    final loader = PrintImageLoader(
      baseUrl: 'https://example.supabase.co',
      readBytes: (_) async => Uint8List.fromList('<svg/>'.codeUnits),
    );
    await expectLater(
      loader.load('templates/vector.png'),
      throwsA(isA<PrintImageLoadException>().having(
        (error) => error.error,
        'error',
        PrintImageLoadError.unsupportedFormat,
      )),
    );
  });
}
