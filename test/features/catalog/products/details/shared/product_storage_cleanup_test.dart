import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/data/services/product_storage_cleanup_impl.dart';

class _ApiClient implements IApiClient {
  final List<String> deletedPaths = [];
  final List<bool> authFlags = [];

  @override
  Future<ApiResult<Unit>> delete(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    required bool requiresAuth,
  }) async {
    deletedPaths.add(path.toStringPath());
    authFlags.add(requiresAuth);
    return const ApiSuccess(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('deletes only validated product-image paths with authentication', () async {
    final apiClient = _ApiClient();
    const path =
        'products/7/00000000-0000-0000-0000-000000000001.webp';
    const cleanup = ProductStorageCleanupImpl;

    await const ProductStorageCleanupImpl(apiClient).deletePaths([path]);

    expect(apiClient.deletedPaths, [
      '/storage/v1/object/product-images/$path',
    ]);
    expect(apiClient.authFlags, [true]);
  });

  test('rejects paths outside the validated product image layout', () async {
    final apiClient = _ApiClient();
    const cleanup = ProductStorageCleanupImpl(apiClient);

    await expectLater(
      cleanup.deletePaths(['brands/7/image.webp']),
      throwsArgumentError,
    );
    expect(apiClient.deletedPaths, isEmpty);
  });
}
