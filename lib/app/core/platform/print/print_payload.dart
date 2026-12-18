import 'dart:typed_data';

/// Platform-neutral content produced by a print encoder.
sealed class PrintPayload {
  const PrintPayload();
}

/// Binary printer-language content such as ESC/POS raster commands.
final class BytesPrintPayload extends PrintPayload {
  const BytesPrintPayload(this.bytes);
  final Uint8List bytes;
}
