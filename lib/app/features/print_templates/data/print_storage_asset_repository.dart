import 'dart:collection';
import 'dart:typed_data';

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
    if (bytes.isEmpty || bytes.length > PrintTemplateLimits.maxImageBytes) {
      return ApiFailure(ApiException.validationError());
    }
    final validatedBytes = Uint8List.fromList(bytes);
    final format = PrintImageAssetLoader.formatOf(validatedBytes);
    if (format == null ||
        !PrintImageAssetLoader.isSafeAssetPath(name) ||
        name.contains('/') ||
        !format.extensions.contains(name.split('.').last.toLowerCase())) {
      return ApiFailure(ApiException.validationError());
    }
    try {
      (await PrintImageAssetLoader.decode(validatedBytes)).dispose();
    } on Object {
      return ApiFailure(ApiException.validationError());
    }
    if (!_authorized) return ApiFailure(ApiException.forbidden());
    return _uploader.uploadObjectKey(
      target: _target,
      image: ImageUpload(
        bytes: validatedBytes,
        fileName: name,
        mimeType: format.mimeType,
      ),
    );
  }
}
