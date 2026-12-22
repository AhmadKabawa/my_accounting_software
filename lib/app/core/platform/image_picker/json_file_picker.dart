import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import 'json_file_save_io.dart'
    if (dart.library.js_interop) 'json_file_save_web.dart'
    as platform;

Future<bool> saveJsonFile({required String name, required String json}) =>
    platform.saveJsonFile(name: name, json: json);

abstract interface class JsonFilePicker {
  Future<String?> pick({required int maxBytes});
}

final class PlatformJsonFilePicker implements JsonFilePicker {
  const PlatformJsonFilePicker();

  @override
  Future<String?> pick({required int maxBytes}) async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: false,
      withReadStream: true,
    );
    final file = selection?.files.single;
    if (file == null) return null;
    if (file.size > maxBytes) throw const JsonFileTooLarge();

    final stream = file.readStream;
    if (stream == null) throw const FormatException('File is unreadable.');
    final bytes = <int>[];
    await for (final chunk in stream) {
      if (bytes.length + chunk.length > maxBytes) {
        throw const JsonFileTooLarge();
      }
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }
}

final class JsonFileTooLarge implements Exception {
  const JsonFileTooLarge();
}
