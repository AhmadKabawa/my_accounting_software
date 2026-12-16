import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

void main() {
  test('packs a padded byte width and valid raster rows', () {
    final rgba = Uint8List(9 * 2 * 4);
    for (var i = 0; i < 9 * 2; i++) {
      rgba[i * 4] = 255;
      rgba[i * 4 + 1] = 255;
      rgba[i * 4 + 2] = 255;
      rgba[i * 4 + 3] = 255;
    }
    rgba[0] = 0;
    final packed = EscPosRasterPacker.pack(
      rgba: rgba, width: 9, height: 2,
    );

    expect(packed.sublist(0, 8), [0x1D, 0x76, 0x30, 0, 2, 0, 2, 0]);
    expect(packed, hasLength(12));
    expect(packed[8], 0x80);
  });

  test('rejects inconsistent pixel buffers', () {
    expect(
      () => EscPosRasterPacker.pack(
        rgba: Uint8List(4), width: 2, height: 2,
      ),
      throwsArgumentError,
    );
  });
}
