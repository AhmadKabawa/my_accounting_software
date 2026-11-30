import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/features/catalog/brands/data/datasources/brands_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_list_query.dart';

class _BrandsApiClient extends Fake implements IApiClient {
  Map<String, dynamic>? requestedQuery;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    required PaginatedParser parser,
    required int page,
    required int limit,
  }) async {
    requestedQuery = queryParameters;
    return ApiSuccess(
      PaginatedResult<T>(
        items: const [],
        totalCount: 0,
        currentPage: page,
        totalPages: 0,
      ),
    );
  }
}

void main() {
  test('brand search removes user wildcard from ilike pattern', () async {
    final api = _BrandsApiClient();
    final source = BrandsRemoteDataSourceImpl(
      api,
      StorageImageUploader(api),
    );

    await source.getBrands(const BrandListQuery(search: 'a*b'));

    expect(
      api.requestedQuery?['or'],
      '(name.ilike."*ab*",slug.ilike."*ab*",description.ilike."*ab*")',
    );
  });
}
