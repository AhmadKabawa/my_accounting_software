import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/data/products_endpoint.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';

class ProductStorageCleanupImpl implements ProductStorageCleanup {
  const ProductStorageCleanupImpl(this._apiClient);

  final IApiClient _apiClient;

  static final _allowedPath = RegExp(
    r'^(products|colors)/[1-9][0-9]*/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\\.(jpg|jpeg|png|webp)$',
  );

  @override
  Future<void> deletePaths(List<String> paths) async {
    final failedPaths = <String>[];
    for (final path in paths.toSet()) {
      if (!_allowedPath.hasMatch(path)) {
        throw ArgumentError.value(path, 'path', 'Invalid product image path');
      }
      final encodedPath = path.split('/').map(encodePathSegment).join('/');
      final result = await _apiClient.delete(
        ProductsEndpoint.deleteProductImage(encodedPath),
        requiresAuth: true,
      );
      switch (result) {
        case ApiSuccess<Unit>():
          break;
        case ApiFailure<Unit>():
          failedPaths.add(path);
      }
    }
    if (failedPaths.isNotEmpty) {
      throw ProductStorageCleanupException(List.unmodifiable(failedPaths));
    }
  }
}
