import 'dart:typed_data';

/// Packs RGBA pixels into the ESC/POS GS v 0 raster bit-image command.
abstract final class EscPosRasterPacker {
  static Uint8List pack({
    required Uint8List rgba,
    required int width,
    required int height,
    int threshold = 180,
  }) {
    if (width <= 0 || height <= 0 || rgba.length != width * height * 4) {
      throw ArgumentError('Invalid raster dimensions or pixel buffer.');
    }
    final widthBytes = (width + 7) ~/ 8;
    final output = BytesBuilder(copy: false)
      ..add([
        0x1D,
        0x76,
        0x30,
        0x00,
        widthBytes & 0xFF,
        (widthBytes >> 8) & 0xFF,
        height & 0xFF,
        (height >> 8) & 0xFF,
      ]);
    final pixels = Uint8List(widthBytes * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final offset = (y * width + x) * 4;
        final alpha = rgba[offset + 3] / 255;
        final red = rgba[offset] * alpha + 255 * (1 - alpha);
        final green = rgba[offset + 1] * alpha + 255 * (1 - alpha);
        final blue = rgba[offset + 2] * alpha + 255 * (1 - alpha);
        final luminance = 0.299 * red + 0.587 * green + 0.114 * blue;
        if (luminance < threshold) {
          pixels[y * widthBytes + x ~/ 8] |= 0x80 >> (x % 8);
        }
      }
    }
    output.add(pixels);
    return output.takeBytes();
  }
}
