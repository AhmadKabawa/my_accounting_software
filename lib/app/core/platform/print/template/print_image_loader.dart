import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';

import 'print_template_limits.dart';

typedef PrintImageBytesReader = Future<Uint8List> Function(Uri uri);

enum PrintImageLoadError {
  invalidPath,
  tooLarge,
  unsupportedFormat,
  invalidDimensions,
  invalidImage,
  unavailable,
}

final class PrintImageLoadException implements Exception {
  const PrintImageLoadException(this.error);

  final PrintImageLoadError error;

  @override
  String toString() => 'Print image load failed: ${error.name}';
}

/// Loads public print-assets objects and rejects unsafe or oversized images
/// before asking the platform codec to decode them.
final class PrintImageLoader {
  PrintImageLoader({
    required this.baseUrl,
    PrintImageBytesReader? readBytes,
    Dio? dio,
  }) : _dio = dio ?? Dio(BaseOptions(
         headers: {'apikey': AppConfig.supabaseAnonKey},
         connectTimeout: const Duration(seconds: 10),
         receiveTimeout: const Duration(seconds: 15),
         followRedirects: false,
         maxRedirects: 0,
       )) {
    _readBytes = readBytes ?? ((uri) => _readNetwork(uri, _dio));
  }

  final String baseUrl;
  final Dio _dio;
  late final PrintImageBytesReader _readBytes;

  Future<ui.Image> load(String assetPath) async {
    final uri = _assetUri(assetPath);
    final Uint8List bytes;
    try {
      bytes = await _readBytes(uri);
    } on PrintImageLoadException {
      rethrow;
    } on Object {
      throw const PrintImageLoadException(PrintImageLoadError.unavailable);
    }
    if (bytes.length > PrintTemplateLimits.maxImageBytes) {
      throw const PrintImageLoadException(PrintImageLoadError.tooLarge);
    }

    final dimensions = _dimensions(bytes);
    if (dimensions.width < 1 ||
        dimensions.height < 1 ||
        dimensions.width > PrintTemplateLimits.maxImageDimensionPx ||
        dimensions.height > PrintTemplateLimits.maxImageDimensionPx ||
        dimensions.width * dimensions.height >
            PrintTemplateLimits.maxImagePixels) {
      throw const PrintImageLoadException(
        PrintImageLoadError.invalidDimensions,
      );
    }

    final ui.Codec codec;
    try {
      codec = await ui.instantiateImageCodec(bytes);
    } on Object {
      throw const PrintImageLoadException(PrintImageLoadError.invalidImage);
    }
    try {
      final frame = await codec.getNextFrame();
      if (frame.image.width != dimensions.width ||
          frame.image.height != dimensions.height) {
        frame.image.dispose();
        throw const PrintImageLoadException(PrintImageLoadError.invalidImage);
      }
      return frame.image;
    } on PrintImageLoadException {
      rethrow;
    } on Object {
      throw const PrintImageLoadException(PrintImageLoadError.invalidImage);
    } finally {
      codec.dispose();
    }
  }

  Uri _assetUri(String path) {
    if (path.isEmpty ||
        path.length > PrintTemplateLimits.maxImageAssetPathLength ||
        path.startsWith('/') ||
        path.contains('..') ||
        path.contains('\\') ||
        path.contains('?') ||
        path.contains('#') ||
        path.contains('://') ||
        !RegExp(r'^[A-Za-z0-9._/-]+$').hasMatch(path) ||
        path.split('/').any((part) => part.isEmpty || part == '.')) {
      throw const PrintImageLoadException(PrintImageLoadError.invalidPath);
    }
    final base = Uri.parse(baseUrl);
    if (base.scheme != 'https' || base.host.isEmpty) {
      throw const PrintImageLoadException(PrintImageLoadError.invalidPath);
    }
    final encodedPath = path;
    return base.replace(
      path: '/storage/v1/object/public/print-assets/$encodedPath',
      query: null,
      fragment: null,
    );
  }

  static Future<Uint8List> _readNetwork(Uri uri, Dio? client) async {
    final dio = client ?? Dio(BaseOptions(
      headers: {'apikey': AppConfig.supabaseAnonKey},
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ));
    final token = CancelToken();
    try {
      final response = await dio.getUri<List<int>>(
        uri,
        options: Options(responseType: ResponseType.bytes),
        cancelToken: token,
        onReceiveProgress: (received, total) {
          if (received > PrintTemplateLimits.maxImageBytes) {
            token.cancel('Print image exceeds the byte limit.');
          }
        },
      );
      if (response.statusCode == null ||
          response.statusCode! < 200 ||
          response.statusCode! >= 300) {
        throw const PrintImageLoadException(PrintImageLoadError.unavailable);
      }
      final data = response.data;
      if (data == null) {
        throw const PrintImageLoadException(PrintImageLoadError.unavailable);
      }
      if (data.length > PrintTemplateLimits.maxImageBytes) {
        throw const PrintImageLoadException(PrintImageLoadError.tooLarge);
      }
      return Uint8List.fromList(data);
    } on DioException {
      if (token.isCancelled) {
        throw const PrintImageLoadException(PrintImageLoadError.tooLarge);
      }
      rethrow;
    }
  }

  static _ImageDimensions _dimensions(Uint8List bytes) {
    if (_isPng(bytes)) return _pngDimensions(bytes);
    if (_isJpeg(bytes)) return _jpegDimensions(bytes);
    if (_isWebP(bytes)) return _webpDimensions(bytes);
    throw const PrintImageLoadException(
      PrintImageLoadError.unsupportedFormat,
    );
  }

  static bool _isPng(Uint8List bytes) =>
      bytes.length >= 24 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0d &&
      bytes[5] == 0x0a &&
      bytes[6] == 0x1a &&
      bytes[7] == 0x0a;

  static _ImageDimensions _pngDimensions(Uint8List bytes) {
    if (String.fromCharCodes(bytes.sublist(12, 16)) != 'IHDR' ||
        ByteData.sublistView(bytes).getUint32(8, Endian.big) != 13) {
      throw const PrintImageLoadException(
        PrintImageLoadError.unsupportedFormat,
      );
    }
    final data = ByteData.sublistView(bytes);
    return _ImageDimensions(
      data.getUint32(16, Endian.big),
      data.getUint32(20, Endian.big),
    );
  }

  static bool _isJpeg(Uint8List bytes) =>
      bytes.length >= 4 && bytes[0] == 0xff && bytes[1] == 0xd8;

  static _ImageDimensions _jpegDimensions(Uint8List bytes) {
    var offset = 2;
    while (offset + 4 < bytes.length) {
      while (offset < bytes.length && bytes[offset] != 0xff) {
        offset++;
      }
      while (offset < bytes.length && bytes[offset] == 0xff) {
        offset++;
      }
      if (offset >= bytes.length) break;
      final marker = bytes[offset++];
      if (marker == 0xd8 || marker == 0xd9 ||
          (marker >= 0xd0 && marker <= 0xd7)) {
        continue;
      }
      if (offset + 2 > bytes.length) break;
      final length = (bytes[offset] << 8) | bytes[offset + 1];
      if (length < 2 || offset + length > bytes.length) break;
      if (_isJpegStartOfFrame(marker)) {
        if (length < 7) break;
        final height = (bytes[offset + 3] << 8) | bytes[offset + 4];
        final width = (bytes[offset + 5] << 8) | bytes[offset + 6];
        return _ImageDimensions(width, height);
      }
      offset += length;
    }
    throw const PrintImageLoadException(PrintImageLoadError.invalidImage);
  }

  static bool _isJpegStartOfFrame(int marker) =>
      marker == 0xc0 || marker == 0xc1 || marker == 0xc2 || marker == 0xc3 ||
      marker == 0xc5 || marker == 0xc6 || marker == 0xc7 || marker == 0xc9 ||
      marker == 0xca || marker == 0xcb || marker == 0xcd || marker == 0xce ||
      marker == 0xcf;

  static bool _isWebP(Uint8List bytes) =>
      bytes.length >= 25 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';

  static _ImageDimensions _webpDimensions(Uint8List bytes) {
    final kind = String.fromCharCodes(bytes.sublist(12, 16));
    if (kind == 'VP8X' && bytes.length >= 30) {
      return _ImageDimensions(
        1 + bytes[24] + (bytes[25] << 8) + (bytes[26] << 16),
        1 + bytes[27] + (bytes[28] << 8) + (bytes[29] << 16),
      );
    }
    if (kind == 'VP8L' && bytes.length >= 25 && bytes[20] == 0x2f) {
      return _ImageDimensions(
        1 + bytes[21] + ((bytes[22] & 0x3f) << 8),
        1 + ((bytes[22] & 0xc0) >> 6) + (bytes[23] << 2) +
            ((bytes[24] & 0x0f) << 10),
      );
    }
    if (kind == 'VP8 ' &&
        bytes.length >= 30 &&
        bytes[23] == 0x9d &&
        bytes[24] == 0x01 &&
        bytes[25] == 0x2a) {
      return _ImageDimensions(
        (bytes[26] | (bytes[27] << 8)) & 0x3fff,
        (bytes[28] | (bytes[29] << 8)) & 0x3fff,
      );
    }
    throw const PrintImageLoadException(PrintImageLoadError.invalidImage);
  }
}

final class _ImageDimensions {
  const _ImageDimensions(this.width, this.height);
  final int width;
  final int height;
}
