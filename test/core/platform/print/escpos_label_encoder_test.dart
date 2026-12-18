import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

class _FakeRenderer extends RasterLabelRenderer {
  @override
  Future<RasterLabel> render(LabelSpec label, PrinterProfile profile) async {
    final rgba = Uint8List(8 * 2 * 4);
    for (var i = 0; i < 16; i++) {
      rgba[i * 4] = 255;
      rgba[i * 4 + 1] = 255;
      rgba[i * 4 + 2] = 255;
      rgba[i * 4 + 3] = 255;
    }
    rgba[0] = 0;
    return RasterLabel(width: 8, height: 2, rgba: rgba);
  }
}

void main() {
  test('rejects gap and black-mark media until a sensing encoder exists', () {
    final encoder = EscPosLabelEncoder(renderer: _FakeRenderer());
    expect(
      encoder.supports(PrinterProfiles.escPos480(MediaPresets.label50x30)),
      isFalse,
    );
    expect(
      encoder.supports(
        PrinterProfile(
          id: 'mark',
          language: PrinterLanguage.escPos,
          transport: PrinterTransportKind.serial,
          media: const MediaSpec(
            kind: MediaKind.blackMark,
            widthMm: 50,
            heightMm: 30,
          ),
        ),
      ),
      isFalse,
    );
  });

  test(
    'emits initialize, one raster per label and one cut per label',
    () async {
      final encoder = EscPosLabelEncoder(renderer: _FakeRenderer());
      final profile = PrinterProfile(
        id: 'test',
        language: PrinterLanguage.escPos,
        transport: PrinterTransportKind.serial,
        media: MediaPresets.rollCard50x30,
        printableWidthDots: 8,
        cutAfterEachLabel: true,
      );
      final batch = LabelBatch(
        labels: [
          LabelSpec(elements: const [LabelText(text: 'one')]),
          LabelSpec(elements: const [LabelText(text: 'two')]),
        ],
      );

      final payload = await encoder.encode(batch, profile) as BytesPrintPayload;
      final bytes = payload.bytes;

      expect(bytes.sublist(0, 2), [0x1B, 0x40]);
      expect(bytes.last, 0x00);
      var cuts = 0;
      for (var i = 0; i <= bytes.length - 4; i++) {
        if (bytes[i] == 0x1D &&
            bytes[i + 1] == 0x56 &&
            bytes[i + 2] == 0x42 &&
            bytes[i + 3] == 0x00) {
          cuts++;
        }
      }
      expect(cuts, 2);
    },
  );
}
