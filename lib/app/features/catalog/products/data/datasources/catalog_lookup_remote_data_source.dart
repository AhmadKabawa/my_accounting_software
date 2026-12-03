import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

abstract interface class CatalogLookupRemoteDataSource {
  Future<ApiResult<List<CatalogLookup>>> getLookup(CatalogLookupKind kind);\n  Future<ApiResult<List<CatalogLookup>>> getLookupForSearch(\n    CatalogLookupKind kind, {required bool activeOnly});
}

class CatalogLookupRemoteDataSourceImpl
    implements CatalogLookupRemoteDataSource {
  const CatalogLookupRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;
  @override
  Future<ApiResult<List<CatalogLookup>>> getLookup(CatalogLookupKind kind) =>
      _apiClient.get<List<CatalogLookup>>(
        AppEndpoint('/rest/v1/${kind.table}'),
        queryParameters: {
          'select': 'id,name',
          'order': 'name.asc',
          'is_active': 'eq.true',
        },
        fromJsonList: (rows) => rows.map((row) {
          if (row is! Map<String, dynamic>)
            throw const FormatException('Invalid catalog lookup row');
          final rawId = row['id'];
          final id = rawId is int
              ? rawId
              : int.tryParse(rawId?.toString() ?? '');
          final name = row['name'];
          if (id == null || name is! String)
            throw const FormatException('Invalid catalog lookup fields');
          return CatalogLookup(id: id, name: name);
        }).toList(),
      );
}
