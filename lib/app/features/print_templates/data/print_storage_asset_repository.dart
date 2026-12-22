import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/utils/logger.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/core/network/storage/storage_target.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../domain/print_asset_repository.dart';
import '../domain/print_image_policy.dart';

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
  // Leave room for PNG overhead even with poorly compressible RGBA pixels.
  static const _resizeDimensionForByteLimit = 700;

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
    if (bytes.length > printImagePolicy.maxBytes) {
      return _validationFailure('PRINT_IMAGE_PICK_TOO_LARGE');
    }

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
    } on _ImageDecodeFailed {
      return _validationFailure('PRINT_IMAGE_CORRUPT');
    } catch (error, stackTrace) {
      Logger.error(
        'Print image preparation failed (${error.runtimeType}).',
        error: error,
        stackTrace: stackTrace,
      );
      return ApiFailure(ApiException.unknown());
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
      final source = await _decode(() => ui.ImageDescriptor.encoded(buffer));
      descriptor = source;
      final width = source.width;
      final height = source.height;
      if (width < 1 || height < 1) throw const _ImageDimensionsInvalid();

      final needsResize =
          bytes.length > _maxUploadBytes ||
          width > _maxUploadDimension ||
          height > _maxUploadDimension;
      // Downsample during decode to avoid expanding a large source bitmap.
      final longestSide = width > height ? width : height;
      final dimensionLimit = bytes.length > _maxUploadBytes
          ? _resizeDimensionForByteLimit
          : _resizeDimension;
      final scale = longestSide > dimensionLimit
          ? dimensionLimit / longestSide
          : 1.0;
      final decoder = await _decode(
        () => source.instantiateCodec(
          targetWidth: needsResize
              ? (width * scale).round().clamp(1, dimensionLimit)
              : null,
          targetHeight: needsResize
              ? (height * scale).round().clamp(1, dimensionLimit)
              : null,
        ),
      );
      codec = decoder;
      final decoded = (await _decode(decoder.getNextFrame)).image;
      image = decoded;
      if (!needsResize) return bytes;
      final data = await decoded.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Resized image could not be encoded.');
      if (data.lengthInBytes > _maxUploadBytes) throw const _ImageTooLarge();
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  // Flutter surfaces invalid image data as an untyped Exception. Restrict
  // classification to codec calls, leaving encoding and other errors intact.
  Future<T> _decode<T>(Future<T> Function() decode) async {
    try {
      return await decode();
    } on Exception {
      throw const _ImageDecodeFailed();
    }
  }
}

final class _ImageDecodeFailed implements Exception {
  const _ImageDecodeFailed();
}

final class _ImageTooLarge implements Exception {
  const _ImageTooLarge();
}

final class _ImageDimensionsInvalid implements Exception {
  const _ImageDimensionsInvalid();
}
