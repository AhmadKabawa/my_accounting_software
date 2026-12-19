import 'dart:typed_data';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('requests only the public print-assets object path over HTTPS', () async {
    Uri? requested;
    final loader = PrintImageLoader(
      baseUrl: 'https://example.supabase.co',
      readBytes: (uri) async {
        requested = uri;
        return Uint8List(0);
      },
    );
    await expectLater(
      loader.load('templates/logo.png'),
      throwsA(isA<PrintImageLoadException>()),
    );
    expect(requested?.scheme, 'https');
    expect(
      requested?.path,
      '/storage/v1/object/public/print-assets/templates/logo.png',
    );
  });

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

  test('rejects image dimensions before decoding a pixel bomb', () async {
    final bytes = Uint8List(24);
    bytes.setRange(0, 8, [137, 80, 78, 71, 13, 10, 26, 10]);
    final data = ByteData.sublistView(bytes);
    data.setUint32(8, 13, Endian.big);
    bytes.setRange(12, 16, 'IHDR'.codeUnits);
    data.setUint32(16, 5000, Endian.big);
    data.setUint32(20, 1, Endian.big);
    final loader = PrintImageLoader(
      baseUrl: 'https://example.supabase.co',
      readBytes: (_) async => bytes,
    );
    await expectLater(
      loader.load('templates/oversized-dimensions.png'),
      throwsA(isA<PrintImageLoadException>().having(
        (error) => error.error,
        'error',
        PrintImageLoadError.invalidDimensions,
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
