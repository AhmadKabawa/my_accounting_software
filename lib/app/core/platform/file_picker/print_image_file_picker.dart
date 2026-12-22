import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

typedef PickedPrintImage = ({String name, Uint8List bytes});

Future<PickedPrintImage?> pickPrintImage({required int maxBytes}) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const [
      'png', 'jpg', 'jpeg', 'webp', 'svg', 'heic', 'gif',
    ],
    withData: false,
    withReadStream: true,
  );
  final file = result?.files.single;
  if (file == null) return null;
  if (file.size > maxBytes) {
    throw const FormatException('Image exceeds the size limit.');
  }
  final stream = file.readStream;
  if (stream == null) throw const FormatException('Image could not be read.');
  final bytes = BytesBuilder();
  await for (final chunk in stream) {
    if (bytes.length + chunk.length > maxBytes) {
      throw const FormatException('Image exceeds the size limit.');
    }
    bytes.add(chunk);
  }
  return (name: file.name, bytes: bytes.takeBytes());
}
