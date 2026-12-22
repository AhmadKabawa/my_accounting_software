import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

Future<bool> saveJsonFile({required String name, required String json}) async {
  final bytes = Uint8List.fromList(utf8.encode(json));
  final path = await FilePicker.platform.saveFile(
    fileName: name,
    type: FileType.custom,
    allowedExtensions: const ['json'],
    bytes: bytes,
  );
  if (path == null) return false;
  // The desktop picker returns a destination; mobile pickers write the bytes.
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await File(path).writeAsBytes(bytes, flush: true);
  }
  return true;
}
