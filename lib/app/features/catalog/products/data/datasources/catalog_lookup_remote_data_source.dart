import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';

abstract interface class CatalogLookupRemoteDataSource {
  Future<ApiResult<List<CatalogLookup>>> getLookup(CatalogLookupKind kind);

  Future<ApiResult<PaginatedResult<CatalogLookup>>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  );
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
        fromJsonList: _parseRows,
      );

  @override
  Future<ApiResult<PaginatedResult<CatalogLookup>>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    return _apiClient.getPaginated<CatalogLookup>(
      AppEndpoint('/rest/v1/${kind.table}'),
      fromJson: _parseRow,
      page: query.page,
      limit: query.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': 'id,name',
        'order': 'name.asc,id.asc',
        'is_active': 'eq.true',
        if (term.isNotEmpty) 'name': 'ilike."*$term*"',
        if (kind == CatalogLookupKind.categories && query.parentId != null)
          'parent_id': 'eq.${query.parentId}',
      },
    );
  }

  List<CatalogLookup> _parseRows(List<dynamic> rows) =>
      rows.map(_parseRow).toList();

  CatalogLookup _parseRow(Map<String, dynamic> row) {
    final rawId = row['id'];
    final id = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '');
    final name = row['name'];
    if (id == null || name is! String) {
      throw const FormatException('Invalid catalog lookup fields');
    }
    return CatalogLookup(id: id, name: name);
  }
}
