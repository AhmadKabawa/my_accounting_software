import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model.dart';
import 'package:accounting_software/app/features/catalog/products/data/products_endpoint.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
class ProductsRemoteDataSourceImpl implements ProductsRemoteDataSource {
  const ProductsRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;
  @override
  Future<ApiResult<PaginatedResult<ProductModel>>> getProducts(ProductListQuery query) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    return _apiClient.getPaginated<ProductModel>(ProductsEndpoint.products, fromJson: ProductModel.fromJson, page: query.page, limit: query.pageSize, parser: PaginatedParserPresets.supabase, queryParameters: {
      'select': ProductsEndpoint.select,
      'order': query.sortField.column + '.' + (query.sortAscending ? 'asc' : 'desc') + ',id.asc',
      if (term.isNotEmpty) 'or': '(name.ilike.*' + term + '*,model_code.ilike.*' + term + '*)',
      if (query.productTypeId != null) 'product_type_id': 'eq.' + query.productTypeId.toString(),
      if (query.brandId != null) 'brand_id': 'eq.' + query.brandId.toString(),
      if (query.status != ProductStatusFilter.all) 'status': 'eq.' + query.status.name,
      'product_categories.is_primary': 'eq.true',
      'product_images.is_primary': 'eq.true',
    });
  }
}
