import 'dart:typed_data';

/// An image the user chose, already read into memory.
class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;

  /// e.g. `image/png`; derived from the file extension.
  final String mimeType;
}

/// Platform-independent "choose one image" capability.
abstract interface class ImagePickerPort {
  /// Returns null when the user cancels.
  Future<PickedImage?> pickImage();
}

/// Optional batch capability. Existing single-image consumers keep using
/// [ImagePickerPort], while batch editors can opt in without duplicating
/// platform-specific file-picker code.
abstract interface class MultiImagePickerPort implements ImagePickerPort {
  /// Returns an empty list when the user cancels.
  Future<List<PickedImage>> pickImages();
}
