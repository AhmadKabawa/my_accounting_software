import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/descriptive_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/datasources/product_descriptive_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/entities/product_descriptive_data.dart';

class ProductDescriptiveRemoteDataSourceImpl
    implements ProductDescriptiveRemoteDataSource {
  const ProductDescriptiveRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  Future<ApiResult<List<Map<String, Object?>>>> _rows(
    AppEndpoint endpoint,
    String projection,
    int productId,
  ) => _api.get<List<Map<String, Object?>>>(
    endpoint,
    queryParameters: {
      'select': projection,
      'product_id': 'eq.$productId',
    },
    fromJsonList: (rows) => rows
        .map((row) => Map<String, Object?>.from(row as Map))
        .toList(growable: false),
    requiresAuth: true,
  );

  ApiFailure<T>? _failure<T, R>(ApiResult<R> result) => result.when(
    success: (_) => null,
    failure: (exception) => ApiFailure<T>(exception),
  );

  int? _int(Object? value) => int.tryParse(value.toString());

  List<int> _ids(List<Map<String, Object?>> rows, String key) => [
    for (final row in rows)
      if (_int(row[key]) != null) _int(row[key])!,
  ];

  @override
  Future<ApiResult<ProductDescriptiveData>> load(int productId) async {
    if (productId <= 0) {
      return const ApiSuccess(
        ProductDescriptiveData(
          ageGroups: [],
          seasons: [],
          collections: [],
          sports: [],
          tags: [],
          materials: [],
          fabrics: [],
          careInstructions: [],
        ),
      );
    }
    final responses = await Future.wait([
      _rows(DescriptiveEndpoints.ageGroups, 'age_group_id', productId),
      _rows(DescriptiveEndpoints.seasons, 'season_id', productId),
      _rows(DescriptiveEndpoints.collections, 'collection_id', productId),
      _rows(DescriptiveEndpoints.sports, 'sport_id', productId),
      _rows(DescriptiveEndpoints.tags, 'tag_id', productId),
      _rows(
        DescriptiveEndpoints.materials,
        'material_id,percentage,is_primary',
        productId,
      ),
      _rows(
        DescriptiveEndpoints.fabrics,
        'fabric_type_id,is_primary,notes',
        productId,
      ),
      _rows(
        DescriptiveEndpoints.careInstructions,
        'care_instruction_id,sort_order,notes',
        productId,
      ),
    ]);
    ApiFailure<ProductDescriptiveData>? failure;
    for (final response in responses) {
      failure ??= _failure<ProductDescriptiveData, List<Map<String, Object?>>>(
        response,
      );
    }
    if (failure != null) return failure;

    final rows = [
      for (final response in responses)
        (response as ApiSuccess<List<Map<String, Object?>>>).data,
    ];
    return ApiSuccess(
      ProductDescriptiveData(
        ageGroups: _ids(rows[0], 'age_group_id'),
        seasons: _ids(rows[1], 'season_id'),
        collections: _ids(rows[2], 'collection_id'),
        sports: _ids(rows[3], 'sport_id'),
        tags: _ids(rows[4], 'tag_id'),
        materials: List.unmodifiable(rows[5]),
        fabrics: List.unmodifiable(rows[6]),
        careInstructions: List.unmodifiable(rows[7]),
      ),
    );
  }
}
