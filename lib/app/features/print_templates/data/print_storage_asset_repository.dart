import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/core/network/storage/storage_target.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../domain/print_asset_repository.dart';

final class PrintStorageAssetRepository implements PrintAssetRepository {
  const PrintStorageAssetRepository(this._api, this._uploader, this._access);

  static const _target = StorageTarget(
    bucket: 'print-assets',
    folder: 'templates',
  );
  static const _maxKeys = 200;
  static const _maxUploadBytes = PrintTemplateLimits.maxImageBytes;
  static const _maxUploadDimension = PrintTemplateLimits.maxImageDimensionPx;
  static const _resizeDimension = 1200;

  final IApiClient _api;
  final StorageImageUploader _uploader;
  final AccessCubit _access;

  bool get _authorized =>
      _access.state.isReady && _access.can(Permissions.printTemplates.manage);

  @override
  Future<ApiResult<List<String>>> list() async {
    final prefixes = Queue<String>.of(['', _target.folder]);
    final visited = <String>{};
    final files = <String>{};
    while (prefixes.isNotEmpty &&
        files.length < _maxKeys &&
        visited.length < _maxKeys) {
      if (!_authorized) return ApiFailure(ApiException.forbidden());
      final prefix = prefixes.removeFirst();
      if (!visited.add(prefix)) continue;
      final result = await _api.post<List<Map<String, Object?>>>(
        const AppEndpoint('/storage/v1/object/list/print-assets'),
        data: {
          'prefix': prefix,
          'limit': _maxKeys,
          'sortBy': {'column': 'name', 'order': 'asc'},
        },
        fromJsonList: (rows) =>
            rows.whereType<Map<String, Object?>>().toList(growable: false),
        requiresAuth: true,
      );
      if (!_authorized) return ApiFailure(ApiException.forbidden());
      switch (result) {
        case ApiFailure(:final exception):
          return ApiFailure(exception);
        case ApiSuccess(:final data):
          for (final item in data) {
            final name = item['name'];
            if (name is! String || name.contains('/')) continue;
            final path = prefix.isEmpty ? name : '$prefix/$name';
            if (item['id'] == null) {
              if (PrintImageAssetLoader.isSafeAssetPath('$path/file.png')) {
                prefixes.add(path);
              }
            } else if (PrintImageAssetLoader.isSafeAssetPath(path)) {
              files.add(path);
              if (files.length == _maxKeys) break;
            }
          }
      }
    }
    return ApiSuccess(List.unmodifiable(files));
  }

  @override
  Future<ApiResult<String>> upload({
    required String name,
    required Uint8List bytes,
  }) async {
    if (!_authorized) return ApiFailure(ApiException.forbidden());
    if (bytes.isEmpty) return _validationFailure('PRINT_IMAGE_CORRUPT');

    final source = Uint8List.fromList(bytes);
    final format = PrintImageAssetLoader.formatOf(source);
    if (format == null) {
      return _validationFailure('PRINT_IMAGE_UNSUPPORTED_FORMAT');
    }

    Uint8List uploadBytes;
    try {
      uploadBytes = await _prepareImage(source);
    } on _ImageTooLarge {
      return _validationFailure('PRINT_IMAGE_TOO_LARGE');
    } on _ImageDimensionsInvalid {
      return _validationFailure('PRINT_IMAGE_DIMENSIONS');
    } on Object {
      return _validationFailure('PRINT_IMAGE_CORRUPT');
    }

    if (!_authorized) return ApiFailure(ApiException.forbidden());
    return _uploader.uploadObjectKey(
      target: _target,
      image: ImageUpload(
        bytes: uploadBytes,
        // The picker name is display metadata only. StorageImageUploader owns
        // the object key and the MIME type is derived from the encoded bytes.
        fileName: name,
        mimeType: PrintImageAssetLoader.formatOf(uploadBytes)!.mimeType,
      ),
    );
  }

  ApiFailure<String> _validationFailure(String code) =>
      ApiFailure(ApiException.validationError(errorCode: code));

  Future<Uint8List> _prepareImage(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final width = descriptor.width;
      final height = descriptor.height;
      if (width < 1 || height < 1) throw const _ImageDimensionsInvalid();

      final needsResize = bytes.length > _maxUploadBytes ||
          width > _maxUploadDimension ||
          height > _maxUploadDimension;
      if (!needsResize) {
        codec = await descriptor.instantiateCodec();
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        return bytes;
      }

      // Downsample during decode so a 5000px source is never fully expanded
      // into a large uncompressed bitmap by this upload path.
      final scale = _resizeDimension / (width > height ? width : height);
      final targetWidth = (width * (scale < 1 ? scale : 1))
          .round()
          .clamp(1, _resizeDimension)
          .toInt();
      final targetHeight = (height * (scale < 1 ? scale : 1))
          .round()
          .clamp(1, _resizeDimension)
          .toInt();
      codec = await descriptor.instantiateCodec(
        targetWidth: targetWidth,
        targetHeight: targetHeight,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw const _ImageTooLarge();
      final encoded = Uint8List.fromList(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      if (encoded.length > _maxUploadBytes) throw const _ImageTooLarge();
      return encoded;
    } on _ImageTooLarge {
      rethrow;
    } on _ImageDimensionsInvalid {
      rethrow;
    } on Object {
      rethrow;
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }
}

final class _ImageTooLarge implements Exception {
  const _ImageTooLarge();
}

final class _ImageDimensionsInvalid implements Exception {
  const _ImageDimensionsInvalid();
}
