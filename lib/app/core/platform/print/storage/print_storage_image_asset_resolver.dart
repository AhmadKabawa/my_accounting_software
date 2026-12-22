import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

import '../template/print_image_asset_loader.dart';
import '../template/print_template_limits.dart';

/// Read-only access to the public print-assets bucket.
/// No upload, overwrite, delete or cleanup operation is exposed here.
final class PrintStorageImageAssetResolver {
  PrintStorageImageAssetResolver(this._apiClient);

  static const _maxCachedAssets = 12;

  final IApiClient _apiClient;
  final Map<String, Uint8List> _cache = {};
  final Map<String, Future<Uint8List?>> _inFlight = {};

  Future<Uint8List?> resolve(String assetPath) =>
      resolveReference(PrintImageReference.asset(assetPath));

  Future<Uint8List?> resolveReference(PrintImageReference reference) async {
    if (!reference.isSafe) return null;
    final assetPath = reference.cacheKey;
    final cached = _cache.remove(assetPath);
    if (cached != null) {
      _cache[assetPath] = cached;
      return Uint8List.fromList(cached);
    }
    final pending = _inFlight[assetPath];
    if (pending != null) {
      final bytes = await pending;
      return bytes == null ? null : Uint8List.fromList(bytes);
    }
    final request = _fetch(reference);
    _inFlight[assetPath] = request;
    try {
      final bytes = await request;
      return bytes == null ? null : Uint8List.fromList(bytes);
    } finally {
      _inFlight.remove(assetPath);
    }
  }

  /// Confirms that the referenced object can be fetched and safely decoded.
  Future<bool> isValid(String assetPath) async {
    ui.Image? image;
    try {
      final bytes = await resolve(assetPath);
      if (bytes == null) return false;
      image = await PrintImageAssetLoader.decode(bytes);
      return true;
    } on Object {
      return false;
    } finally {
      image?.dispose();
    }
  }

  Future<Uint8List?> _fetch(PrintImageReference reference) async {
    try {
      final encodedPath = reference.key
          .split('/')
          .map(encodePathSegment)
          .join('/');
      final result = await _apiClient.get<Uint8List>(
        AppEndpoint(
          '/storage/v1/object/public/${reference.bucket}/$encodedPath',
        ),
        options: Options(responseType: ResponseType.bytes),
        requiresAuth: false,
      );
      return result.when(
        success: (bytes) {
          if (bytes.isEmpty ||
              bytes.length > PrintTemplateLimits.maxImageBytes) {
            return null;
          }
          final stored = Uint8List.fromList(bytes);
          _cache[reference.cacheKey] = stored;
          while (_cache.length > _maxCachedAssets) {
            _cache.remove(_cache.keys.first);
          }
          return Uint8List.fromList(stored);
        },
        failure: (_) => null,
      );
    } on Object {
      return null;
    }
  }
}
