import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/org/data/org_endpoints.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';

class OrgRemote {
  const OrgRemote(this.api);
  final IApiClient api;

  static const _branchFields = 'id,code,name,address,phone,is_active';
  static const _warehouseFields =
      'id,branch_id,code,name,warehouse_type,is_sellable,'
      'is_online_fulfillment,address,is_active';

  Future<ApiResult<PaginatedResult<Branch>>> branches(
    OrgQuery query, {
    int? branchId,
  }) => api.getPaginated<Branch>(
    OrgEndpoints.branches,
    fromJson: _branch,
    page: query.page,
    limit: query.pageSize,
    parser: PaginatedParserPresets.supabase,
    queryParameters: {
      'select': _branchFields,
      ..._filters(query),
      if (branchId != null) 'id': 'eq.$branchId',
    },
  );

  Future<ApiResult<PaginatedResult<Warehouse>>> warehouses(
    OrgQuery query, {
    required int? branchId,
  }) => api.getPaginated<Warehouse>(
    OrgEndpoints.warehouses,
    fromJson: _warehouse,
    page: query.page,
    limit: query.pageSize,
    parser: PaginatedParserPresets.supabase,
    queryParameters: {
      'select': _warehouseFields,
      ..._filters(query),
      'branch_id': branchId == null ? 'is.null' : 'eq.$branchId',
      if (query.sellable != null) 'is_sellable': 'eq.${query.sellable}',
      if (query.warehouseType case final type?)
        'warehouse_type': 'eq.${type.code}',
    },
  );

  Future<ApiResult<PaginatedResult<int>>> warehouseCount({
    required int? branchId,
    WarehouseType? type,
    bool? active,
  }) => api.getPaginated<int>(
    OrgEndpoints.warehouses,
    fromJson: (row) => row['id'] as int,
    page: 1,
    limit: 1,
    parser: const _ExactCountParser(),
    queryParameters: {
      'select': 'id',
      'branch_id': branchId == null ? 'is.null' : 'eq.$branchId',
      if (type != null) 'warehouse_type': 'eq.${type.code}',
      if (active != null) 'is_active': 'eq.$active',
      'order': 'id.asc',
    },
  );

  Map<String, Object?> _filters(OrgQuery query) {
    final search = PostgrestValue.escapeLike(query.search.trim());
    final order = [
      for (final sort in query.sort.criteria)
        '${sort.field.name}.${sort.ascending ? 'asc' : 'desc'}.nullslast',
      'id.asc',
    ].join(',');
    return {
      'order': order,
      if (search.isNotEmpty)
        'or': '(name.ilike."*$search*",code.ilike."*$search*")',
      if (query.active != null) 'is_active': 'eq.${query.active}',
    };
  }

  Future<ApiResult<Branch>> createBranch(BranchDraft draft) => api.post<Branch>(
    OrgEndpoints.branches,
    data: branchJson(draft),
    options: _representation(),
    fromJsonList: (rows) =>
        PostgrestValue.single(rows, _branch, what: 'branch'),
  );

  Future<ApiResult<Branch>> updateBranch(int id, BranchDraft draft) =>
      api.patch<Branch>(
        OrgEndpoints.branches,
        queryParameters: {'id': 'eq.$id'},
        data: branchJson(draft, includeCode: false),
        options: _representation(),
        fromJsonList: (rows) =>
            PostgrestValue.single(rows, _branch, what: 'branch'),
      );

  Future<ApiResult<Warehouse>> createWarehouse(WarehouseDraft draft) =>
      api.post<Warehouse>(
        OrgEndpoints.warehouses,
        data: warehouseJson(draft),
        options: _representation(),
        fromJsonList: (rows) =>
            PostgrestValue.single(rows, _warehouse, what: 'warehouse'),
      );

  Future<ApiResult<Warehouse>> updateWarehouse(int id, WarehouseDraft draft) =>
      api.patch<Warehouse>(
        OrgEndpoints.warehouses,
        queryParameters: {'id': 'eq.$id'},
        data: warehouseJson(draft),
        options: _representation(),
        fromJsonList: (rows) =>
            PostgrestValue.single(rows, _warehouse, what: 'warehouse'),
      );

  Future<ApiResult<Unit>> branchActive(int id, bool active) => api.patch<Unit>(
    OrgEndpoints.branches,
    queryParameters: {'id': 'eq.$id'},
    data: {'is_active': active},
    options: _representation(),
    fromJsonList: (rows) {
      PostgrestValue.single(rows, _branch, what: 'branch');
      return unit;
    },
  );

  Future<ApiResult<Unit>> warehouseActive(int id, bool active) =>
      api.patch<Unit>(
        OrgEndpoints.warehouses,
        queryParameters: {'id': 'eq.$id'},
        data: {'is_active': active},
        options: _representation(),
        fromJsonList: (rows) {
          PostgrestValue.single(rows, _warehouse, what: 'warehouse');
          return unit;
        },
      );

  Options _representation() =>
      Options(headers: {'Prefer': 'return=representation'});

  static Map<String, Object?> branchJson(
    BranchDraft draft, {
    bool includeCode = true,
  }) => {
    if (includeCode) 'code': draft.code.trim(),
    'name': draft.name.trim(),
    'address': PostgrestValue.nullableTrim(draft.address),
    'phone': PostgrestValue.nullableTrim(draft.phone),
  };

  static Map<String, Object?> warehouseJson(WarehouseDraft draft) => {
    'branch_id': draft.branchId,
    'code': draft.code.trim(),
    'name': draft.name.trim(),
    'warehouse_type': draft.type.code,
    'is_sellable': draft.effectiveSellable,
    'is_online_fulfillment': draft.isOnlineFulfillment,
    'address': PostgrestValue.nullableTrim(draft.address),
  };

  Branch _branch(Map<String, Object?> json) => Branch(
    id: json['id'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    address: json['address'] as String?,
    phone: json['phone'] as String?,
    isActive: json['is_active'] as bool,
  );

  Warehouse _warehouse(Map<String, Object?> json) => Warehouse(
    id: json['id'] as int,
    branchId: json['branch_id'] as int?,
    code: json['code'] as String,
    name: json['name'] as String,
    type: WarehouseType.parse(json['warehouse_type'] as String?),
    isSellable: json['is_sellable'] as bool,
    isOnlineFulfillment: json['is_online_fulfillment'] as bool,
    isActive: json['is_active'] as bool,
    address: json['address'] as String?,
  );
}

class _ExactCountParser extends PaginatedParser {
  const _ExactCountParser() : super(isSupabase: true);

  @override
  PaginatedResult<T> parse<T>(
    dynamic data,
    T Function(dynamic) fromJson, {
    int page = 1,
    int limit = 20,
    int? totalFromHeader,
  }) {
    if (totalFromHeader == null) {
      throw const FormatException('Missing warehouse count in Content-Range');
    }
    return super.parse(
      data,
      fromJson,
      page: page,
      limit: limit,
      totalFromHeader: totalFromHeader,
    );
  }
}
