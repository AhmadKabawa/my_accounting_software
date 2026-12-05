import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model.dart';
import 'package:accounting_software/app/features/catalog/products/data/products_endpoint.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';

class ProductsRemoteDataSourceImpl implements ProductsRemoteDataSource {
  const ProductsRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;
  @override
  Future<ApiResult<PaginatedResult<ProductModel>>> getProducts(
    ProductListQuery query,
  ) async {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final barcodeIds = term.isEmpty
        ? const <int>[]
        : await _findProductIdsByBarcode(term);
    return _apiClient.getPaginated<ProductModel>(
      ProductsEndpoint.products,
      fromJson: ProductModel.fromJson,
      page: query.page,
      limit: query.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': ProductsEndpoint.select,
        'order':
            '${query.sortField.column}.${query.sortAscending ? 'asc' : 'desc'},id.asc',
        if (term.isNotEmpty) 'or': _searchExpression(term, barcodeIds),
        if (query.productTypeId != null)
          'product_type_id': 'eq.${query.productTypeId}',
        if (query.brandId != null) 'brand_id': 'eq.${query.brandId}',
        if (query.status != ProductStatusFilter.all)
          'status': 'eq.${query.status.name}',
        'product_categories.is_primary': 'eq.true',
        'product_images.is_primary': 'eq.true',
      },
    );
  }

  Future<List<int>> _findProductIdsByBarcode(String term) async {
    final result = await _apiClient.get<List<int>>(
      AppEndpoint('/rest/v1/barcodes'),
      queryParameters: {
        'select': 'product_variants!inner(product_id)',
        'barcode': 'ilike."*${term}*"',
        'is_active': 'eq.true',
      },
      fromJsonList: (rows) => rows
          .map((row) {
            if (row is! Map<String, dynamic>) {
              return null;
            }
            final rawVariant = row['product_variants'];
            Map<String, dynamic>? variant;
            if (rawVariant is Map<String, dynamic>) {
              variant = rawVariant;
            } else if (rawVariant is List && rawVariant.isNotEmpty) {
              final first = rawVariant.first;
              if (first is Map<String, dynamic>) {
                variant = first;
              }
            }
            final rawId = variant?['product_id'];
            return rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
          })
          .whereType<int>()
          .toSet()
          .toList(),
    );
    return switch (result) {
      ApiSuccess<List<int>>(:final data) => data,
      ApiFailure<List<int>>(:final exception) => throw exception,
    };
  }

  String _searchExpression(String term, List<int> barcodeIds) {
    final parts = <String>[
      'name.ilike."*${term}*"',
      'model_code.ilike."*${term}*"',
      if (barcodeIds.isNotEmpty) 'id.in.(${barcodeIds.join(',')})',
    ];
    return '(${parts.join(',')})';
  }
}
