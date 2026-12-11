import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_image_url_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/datasources/product_images_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/data/images_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/entities/product_image_entry.dart';

class ProductImagesRemoteDataSourceImpl
    implements ProductImagesRemoteDataSource {
  const ProductImagesRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  Future<ApiResult<List<Map<String, dynamic>>>> _rows(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
  ) => _api.get<List<Map<String, dynamic>>>(
    endpoint,
    queryParameters: query,
    fromJsonList: _maps,
    requiresAuth: true,
  );

  static List<Map<String, dynamic>> _maps(List<dynamic> rows) => [
    for (final row in rows)
      if (row is Map) Map<String, dynamic>.from(row),
  ];

  static int? _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static String? _storagePath(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value);
    final raw = uri != null && uri.hasScheme ? uri.path : value;
    const marker = '/storage/v1/object/public/product-images/';
    final index = raw.indexOf(marker);
    final path = index < 0 ? raw : raw.substring(index + marker.length);
    return path.isEmpty ? null : path;
  }

  ApiFailure<T>? _failure<T, R>(ApiResult<R> result) => result.when(
    success: (_) => null,
    failure: (exception) => ApiFailure<T>(exception),
  );

  @override
  Future<ApiResult<List<ProductImageEntry>>> loadProductImages(
    int productId,
  ) async {
    if (productId <= 0) return const ApiSuccess([]);
    final result = await _rows(
      ProductImagesEndpoints.productImages,
      {
        'select':
            'id,product_id,image_url,image_type,alt_text,is_primary,sort_order',
        'product_id': 'eq.$productId',
        'order': 'sort_order.asc,id.asc',
      },
    );
    final failure =
        _failure<List<ProductImageEntry>, List<Map<String, dynamic>>>(result);
    if (failure != null) return failure;
    final rows = (result as ApiSuccess<List<Map<String, dynamic>>>).data;
    return ApiSuccess([
      for (final row in rows)
        ProductImageEntry(
          id: _int(row['id']),
          storagePath: _storagePath(row['image_url']) ?? '',
          imageType: '${row['image_type'] ?? 'other'}',
          altText: row['alt_text'] as String?,
          isPrimary: row['is_primary'] == true,
          sortOrder: _int(row['sort_order']) ?? 0,
        ),
    ]);
  }

  @override
  Future<ApiResult<List<ProductImageEntry>>> loadColorImages(
    List<int> productColorIds,
  ) async {
    final ids = productColorIds.toSet().toList()..sort();
    if (ids.isEmpty) return const ApiSuccess([]);
    final result = await _rows(
      ProductImagesEndpoints.colorImages,
      {
        'select':
            'id,product_color_id,image_url,image_type,alt_text,is_primary,sort_order',
        'product_color_id': 'in.(${ids.join(',')})',
        'order': 'product_color_id.asc,sort_order.asc,id.asc',
      },
    );
    final failure =
        _failure<List<ProductImageEntry>, List<Map<String, dynamic>>>(result);
    if (failure != null) return failure;
    final rows = (result as ApiSuccess<List<Map<String, dynamic>>>).data;
    return ApiSuccess([
      for (final row in rows)
        ProductImageEntry(
          id: _int(row['id']),
          productColorId: _int(row['product_color_id']),
          storagePath: _storagePath(row['image_url']) ?? '',
          imageType: '${row['image_type'] ?? 'other'}',
          altText: row['alt_text'] as String?,
          isPrimary: row['is_primary'] == true,
          sortOrder: _int(row['sort_order']) ?? 0,
        ),
    ]);
  }

  @override
  Future<ApiResult<String>> uploadImage({
    required ImageUpload image,
    required String storagePath,
  }) async {
    final url = ProductImageUrlResolver.resolve(storagePath);
    if (url == null) {
      throw StateError('The product image storage path is invalid.');
    }
    return _api.post<String>(
      ProductImagesEndpoints.storageObject(storagePath),
      data: image.bytes,
      options: Options(
        headers: {
          'Content-Type': image.normalizedMimeType,
          'x-upsert': 'false',
        },
      ),
      fromJson: (_) => storagePath,
      requiresAuth: true,
    );
  }

  @override
  Future<ApiResult<Set<String>>> readReferencedPaths(int productId) async {
    if (productId <= 0) return const ApiSuccess({});
    final products = await _rows(
      const AppEndpoint('/rest/v1/product_images'),
      {'select': 'image_url', 'product_id': 'eq.$productId'},
    );
    final productsFailure =
        _failure<Set<String>, List<Map<String, dynamic>>>(products);
    if (productsFailure != null) return productsFailure;
    final colors = await _rows(
      const AppEndpoint('/rest/v1/color_images'),
      {
        'select': 'image_url,product_colors!inner(product_id)',
        'product_colors.product_id': 'eq.$productId',
      },
    );
    final colorsFailure =
        _failure<Set<String>, List<Map<String, dynamic>>>(colors);
    if (colorsFailure != null) return colorsFailure;
    final paths = <String>{};
    for (final row
        in (products as ApiSuccess<List<Map<String, dynamic>>>).data) {
      final path = _storagePath(row['image_url']);
      if (path != null) paths.add(path);
    }
    for (final row
        in (colors as ApiSuccess<List<Map<String, dynamic>>>).data) {
      final path = _storagePath(row['image_url']);
      if (path != null) paths.add(path);
    }
    return ApiSuccess(Set.unmodifiable(paths));
  }
}
