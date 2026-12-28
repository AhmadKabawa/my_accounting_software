import 'dart:typed_data';

import 'export_file_io.dart'
    if (dart.library.js_interop) 'export_file_web.dart'
    as platform;

/// Opens the native save picker or downloads the file in the browser.
Future<bool> saveExportFile({
  required String name,
  required Uint8List bytes,
  required String extension,
  required String mimeType,
}) => platform.saveExportFile(
  name: name,
  bytes: bytes,
  extension: extension,
  mimeType: mimeType,
);
