import 'dart:typed_data';
import 'dart:ui' as ui;

import 'print_template_limits.dart';

/// Decodes untrusted image bytes only after enforcing encoded and pixel bounds.
/// The returned image is owned by the caller and must be disposed.
abstract final class PrintImageAssetLoader {
  static bool isSafeAssetPath(String path) {
    if (path.isEmpty ||
        path.length > PrintTemplateLimits.maxImageAssetPathLength ||
        path.startsWith('/') ||
        path.contains(r'\') ||
        path.contains(':') ||
        path.contains('?') ||
        path.contains('#') ||
        !RegExp(r'^[A-Za-z0-9._/-]+$').hasMatch(path)) {
      return false;
    }
    final segments = path.split('/');
    if (segments.any((segment) =>
        segment.isEmpty || segment == '.' || segment == '..')) {
      return false;
    }
    final extension = segments.last.split('.').last.toLowerCase();
    return const {'png', 'jpg', 'jpeg', 'webp'}.contains(extension);
  }

  static Future<ui.Image> decode(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > PrintTemplateLimits.maxImageBytes) {
      throw const FormatException('Image exceeds the encoded size limit.');
    }
    if (!_hasSupportedSignature(bytes)) {
      throw const FormatException('Only PNG, JPEG and WebP images are allowed.');
    }

    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final width = descriptor.width;
      final height = descriptor.height;
      if (width < 1 ||
          height < 1 ||
          width > PrintTemplateLimits.maxImageDimensionPx ||
          height > PrintTemplateLimits.maxImageDimensionPx ||
          width * height > PrintTemplateLimits.maxImagePixels) {
        throw const FormatException('Image dimensions exceed the safe limit.');
      }
      codec = await descriptor.instantiateCodec();
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  static bool _hasSupportedSignature(Uint8List bytes) {
    bool startsWith(List<int> signature) =>
        bytes.length >= signature.length &&
        signature.indexed.every((entry) => bytes[entry.$1] == entry.$2);

    final png = startsWith(const [137, 80, 78, 71, 13, 10, 26, 10]);
    final jpeg = startsWith(const [255, 216, 255]);
    final webp = bytes.length >= 12 &&
        bytes[0] == 82 && bytes[1] == 73 && bytes[2] == 70 && bytes[3] == 70 &&
        bytes[8] == 87 && bytes[9] == 69 && bytes[10] == 66 && bytes[11] == 80;
    return png || jpeg || webp;
  }
}
