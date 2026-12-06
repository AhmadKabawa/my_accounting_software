import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';

abstract interface class CatalogLookupRemoteDataSource {
  Future<ApiResult<List<CatalogLookup>>> getLookup(CatalogLookupKind kind);
  Future<ApiResult<List<CatalogLookup>>> getLookupById(
    CatalogLookupKind kind,
    int id,
  );
  Future<ApiResult<List<CatalogLookup>>> getLookupForSearch(
    CatalogLookupKind kind, {
    required bool activeOnly,
  });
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
        fromJsonList: (rows) => rows.map((row) {
          if (row is! Map<String, dynamic>) {
            throw const FormatException('Invalid catalog lookup row');
          }
          final rawId = row['id'];
          final id = rawId is int
              ? rawId
              : int.tryParse(rawId?.toString() ?? '');
          final name = row['name'];
          if (id == null || name is! String) {
            throw const FormatException('Invalid catalog lookup fields');
          }
          return CatalogLookup(id: id, name: name);
        }).toList(),
      );

  @override
  Future<ApiResult<List<CatalogLookup>>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) => _apiClient.get<List<CatalogLookup>>(
    AppEndpoint('/rest/v1/${kind.table}'),
    queryParameters: {
      'select': _selectFor(kind),
      'id': 'eq.$id',
      'is_active': 'eq.true',
      'limit': '1',
    },
    fromJsonList: (rows) =>
        rows.map((row) => _parseRow(row, kind)).toList(growable: false),
  );

  @override
  Future<ApiResult<List<CatalogLookup>>> getLookupForSearch(
    CatalogLookupKind kind, {
    required bool activeOnly,
  }) => _apiClient.get<List<CatalogLookup>>(
    AppEndpoint('/rest/v1/${kind.table}'),
    queryParameters: {
      'select': _selectFor(kind),
      'order': _orderFor(kind),
      if (activeOnly) 'is_active': 'eq.true',
    },
    fromJsonList: (rows) => rows.map((row) => _parseRow(row, kind)).toList(),
  );

  @override
  Future<ApiResult<PaginatedResult<CatalogLookup>>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) {
    if (!kind.isServerPaged) {
      throw ArgumentError.value(
        kind,
        'kind',
        'Only brands and categories are server-paged',
      );
    }
    final search = query.search.trim();
    final searchFilter = search.isEmpty ? null : _searchFilter(kind, search);
    final codeColumn = _codeColumn(kind);
    final withoutCodeFilter = '(${codeColumn}.is.null,${codeColumn}.eq."")';
    final filters = <String, dynamic>{
      'select': _selectFor(kind),
      'order': _orderFor(kind, query.sort),
      if (query.activeOnly) 'is_active': 'eq.true',
      if (searchFilter != null && query.hasCode != false) 'or': searchFilter,
      if (searchFilter != null && query.hasCode == false)
        'and': '($searchFilter,$withoutCodeFilter)',
      if (searchFilter == null && query.hasCode == false)
        'or': withoutCodeFilter,
      if (kind == CatalogLookupKind.categories && query.parentId != null)
        'parent_id': 'eq.${query.parentId}',
      if (query.hasCode == true)
        'and': '(${codeColumn}.not.is.null,${codeColumn}.neq."")',
      if (query.level == LookupLevel.rootsOnly) 'parent_id': 'is.null',
      if (query.level == LookupLevel.childrenOnly) 'parent_id': 'not.is.null',
    };
    return _apiClient.getPaginated<CatalogLookup>(
      AppEndpoint('/rest/v1/${kind.table}'),
      queryParameters: filters,
      fromJson: (row) => _parseRow(row, kind),
      page: query.page,
      limit: query.pageSize,
    );
  }

  String _selectFor(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.brands => 'id,name,slug',
    CatalogLookupKind.categories => 'id,name,slug,parent_id,sort_order',
    CatalogLookupKind.colors => 'id,name,code,hex_code,sort_order',
    CatalogLookupKind.units => 'id,name,symbol,unit_type',
    CatalogLookupKind.ageGroups => 'id,name,min_age,max_age,sort_order',
    CatalogLookupKind.seasons => 'id,name,code,season_type',
    CatalogLookupKind.collections => 'id,name,code',
    CatalogLookupKind.sports => 'id,name,code,sort_order',
    CatalogLookupKind.tags => 'id,name,slug',
    CatalogLookupKind.materials => 'id,name,code,material_type',
    CatalogLookupKind.fabricTypes => 'id,name,code,fabric_category',
    CatalogLookupKind.careInstructions => 'id,name,code,care_type,sort_order',
    CatalogLookupKind.countries => 'id,name,code',
    CatalogLookupKind.genders => 'id,name,code,sort_order',
    CatalogLookupKind.productTypes => 'id,name,code,sort_order',
  };

  String _orderFor(CatalogLookupKind kind, [LookupSort? sort]) {
    if (sort != null) {
      final column = sort.field == LookupSortField.code
          ? _codeColumn(kind)
          : 'name';
      final direction = sort.ascending ? 'asc' : 'desc';
      return '$column.$direction,id.asc';
    }
    return switch (kind) {
      CatalogLookupKind.categories ||
      CatalogLookupKind.colors ||
      CatalogLookupKind.ageGroups ||
      CatalogLookupKind.sports ||
      CatalogLookupKind.careInstructions ||
      CatalogLookupKind.genders ||
      CatalogLookupKind.productTypes =>
        'sort_order.asc.nullslast,name.asc,id.asc',
      _ => 'name.asc,id.asc',
    };
  }

  String _codeColumn(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.brands || CatalogLookupKind.categories => 'slug',
    _ => 'code',
  };

  String _searchFilter(CatalogLookupKind kind, String value) {
    final escaped = PostgrestValue.escapeLike(value);
    final columns = switch (kind) {
      CatalogLookupKind.brands ||
      CatalogLookupKind.categories => ['name', 'slug'],
      _ => ['name', 'code'],
    };
    return '(${columns.map((column) => '$column.ilike."%$escaped%"').join(',')})';
  }

  CatalogLookup _parseRow(dynamic row, CatalogLookupKind kind) {
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Invalid catalog lookup row');
    }
    int? parseInt(dynamic value) =>
        value is int ? value : int.tryParse(value?.toString() ?? '');
    final id = parseInt(row['id']);
    final name = row['name'];
    if (id == null || name is! String) {
      throw const FormatException('Invalid catalog lookup fields');
    }
    final rawCode = switch (kind) {
      CatalogLookupKind.brands || CatalogLookupKind.categories => row['slug'],
      CatalogLookupKind.colors => row['code'],
      CatalogLookupKind.units => row['symbol'],
      _ => row['code'],
    };
    return CatalogLookup(
      id: id,
      name: name,
      code: rawCode is String ? rawCode : null,
      parentId: kind == CatalogLookupKind.categories
          ? parseInt(row['parent_id'])
          : null,
      sortOrder: parseInt(row['sort_order']),
    );
  }
}
