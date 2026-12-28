import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<bool> saveExportFile({
  required String name,
  required Uint8List bytes,
  required String extension,
  required String mimeType,
}) async {
  final file = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(file);
  try {
    (web.HTMLAnchorElement()
          ..href = url
          ..download = name)
        .click();
    await Future<void>.delayed(Duration.zero);
    return true;
  } finally {
    web.URL.revokeObjectURL(url);
  }
}
