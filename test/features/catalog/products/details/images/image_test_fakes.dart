import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import '../../../support/fake_catalog_api_client.dart';

class ImageTestApi extends FakeCatalogApiClient {
  final Map<String, List<Map<String, dynamic>>> rowsByPath = {};
  bool failUploads = false;

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    final pathValue = path.toStringPath();
    requests.add(
      CatalogApiRequest(
        method: 'GET',
        path: pathValue,
        query: Map<String, dynamic>.of(queryParameters ?? {}),
      ),
    );
    final parser = fromJsonList;
    if (parser == null) throw StateError('Expected list parser for $pathValue');
    return ApiSuccess<T>(parser(rowsByPath[pathValue] ?? const []));
  }

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    requests.add(
      CatalogApiRequest(
        method: 'POST',
        path: path.toStringPath(),
        options: options,
      ),
    );
    if (failUploads) throw StateError('Simulated upload failure');
    final parser = fromJson;
    if (parser == null) throw StateError('Expected URL parser');
    return ApiSuccess<T>(parser(const {}));
  }
}

class ImageTestCleanup implements ProductStorageCleanup {
  final deletedPaths = <String>[];

  @override
  Future<void> deletePaths(List<String> paths) async {
    deletedPaths.addAll(paths);
  }
}
