part of 'print_image_asset_loader.dart';

({int width, int height})? _pngDimensions(ByteData data) {
  // The first PNG chunk must be a complete 13-byte IHDR.
  if (data.lengthInBytes < 33 ||
      data.getUint32(8) != 13 ||
      data.getUint32(12) != 0x49484452) {
    return null;
  }
  final width = data.getUint32(16);
  final height = data.getUint32(20);
  if (width == 0 || height == 0 || width > 0x7fffffff || height > 0x7fffffff) {
    return null;
  }
  return (width: width, height: height);
}

({int width, int height})? _jpegDimensions(ByteData data) {
  final end = data.lengthInBytes;
  var offset = 2; // The SOI marker has already been checked.
  while (offset < end && data.getUint8(offset++) == 0xff) {
    // JPEG permits extra 0xFF fill bytes before a marker.
    while (offset < end && data.getUint8(offset) == 0xff) {
      offset++;
    }
    if (offset >= end) return null;
    final marker = data.getUint8(offset++);
    if (marker == 0 || marker == 0xd8 || marker == 0xd9 || marker == 0xda) {
      return null;
    }
    if (marker == 0x01 || (marker >= 0xd0 && marker <= 0xd7)) continue;
    if (end - offset < 2) return null;
    final length = data.getUint16(offset);
    if (length < 2 || length > end - offset) return null;
    if (marker == 0xc0 || marker == 0xc1 || marker == 0xc2) {
      if (length < 8) return null;
      final height = data.getUint16(offset + 3);
      final width = data.getUint16(offset + 5);
      final components = data.getUint8(offset + 7);
      if (width == 0 ||
          height == 0 ||
          components == 0 ||
          length != 8 + 3 * components) {
        return null;
      }
      return (width: width, height: height);
    }
    offset += length;
  }
  return null;
}

({int width, int height})? _webpDimensions(ByteData data) {
  final end = 8 + data.getUint32(4, Endian.little);
  if (end < 12 || end > data.lengthInBytes) return null;
  var offset = 12;
  while (end - offset >= 8) {
    final chunk = data.getUint32(offset);
    final size = data.getUint32(offset + 4, Endian.little);
    final start = offset + 8;
    final paddedSize = size + (size & 1);
    if (paddedSize > end - start) return null;
    switch (chunk) {
      case 0x56503820: // VP8 lossy
        if (size < 10 ||
            data.getUint8(start).isOdd ||
            data.getUint8(start + 3) != 0x9d ||
            data.getUint16(start + 4) != 0x012a) {
          return null;
        }
        final width = data.getUint16(start + 6, Endian.little) & 0x3fff;
        final height = data.getUint16(start + 8, Endian.little) & 0x3fff;
        if (width == 0 || height == 0) return null;
        return (width: width, height: height);
      case 0x5650384c: // VP8L lossless
        if (size < 5 || data.getUint8(start) != 0x2f) return null;
        final packed = data.getUint32(start + 1, Endian.little);
        if (packed >>> 29 != 0) return null;
        return (
          width: (packed & 0x3fff) + 1,
          height: ((packed >>> 14) & 0x3fff) + 1,
        );
      case 0x56503858: // VP8X extended canvas
        if (size != 10) return null;
        return (
          width: _uint24Le(data, start + 4) + 1,
          height: _uint24Le(data, start + 7) + 1,
        );
    }
    offset = start + paddedSize;
  }
  return null;
}

int _uint24Le(ByteData data, int offset) =>
    data.getUint16(offset, Endian.little) | (data.getUint8(offset + 2) << 16);
