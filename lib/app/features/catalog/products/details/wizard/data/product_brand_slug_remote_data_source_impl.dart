import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_draft_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_brand_slug_remote_data_source.dart';

class ProductBrandSlugRemoteDataSourceImpl
    implements ProductBrandSlugRemoteDataSource {
  const ProductBrandSlugRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;

  @override
  Future<ApiResult<List<String>>> getSlug(int brandId) =>
      _apiClient.get<List<String>>(
        ProductDraftEndpoints.brands,
        queryParameters: {
          'select': 'slug',
          'id': 'eq.$brandId',
          'limit': '1',
        },
        fromJsonList: (rows) => rows
            .whereType<Map<String, dynamic>>()
            .map((row) => row['slug'])
            .whereType<String>()
            .toList(growable: false),
        requiresAuth: true,
      );
}
