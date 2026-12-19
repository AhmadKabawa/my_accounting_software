import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/datasources/product_header_summary_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/models/product_header_summary_model.dart';

class ProductHeaderSummaryRemoteDataSourceImpl
    implements ProductHeaderSummaryRemoteDataSource {
  const ProductHeaderSummaryRemoteDataSourceImpl(this._apiClient);

  final IApiClient _apiClient;

  @override
  Future<ApiResult<List<ProductHeaderSummaryModel>>> getById(
    int productId,
  ) => _apiClient.get<List<ProductHeaderSummaryModel>>(
    const AppEndpoint('/rest/v1/products'),
    queryParameters: {
      'select':
          'id,name,model_code,status,brands(name),product_variants(count),product_images(image_url,is_primary,sort_order),updated_at',
      'id': 'eq.$productId',
      'limit': '1',
    },
    fromJsonList: (rows) => rows
        .whereType<Map<String, dynamic>>()
        .map(ProductHeaderSummaryModel.fromJson)
        .toList(growable: false),
    requiresAuth: true,
  );
}
