import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';

class FinanceMasterRemote {
  FinanceMasterRemote(this.api);

  final IApiClient api;

  static const categories = AppEndpoint('/rest/v1/expense_categories');
  static const reasons = AppEndpoint('/rest/v1/payment_reasons');
  static const gl = AppEndpoint('/rest/v1/gl_accounts');

  AppEndpoint endpoint(FinanceMasterKind kind) =>
      kind == FinanceMasterKind.expenseCategory ? categories : reasons;

  String fields(FinanceMasterKind kind) =>
      kind == FinanceMasterKind.expenseCategory
      ? 'id,name,code,gl_account_id,is_active,'
          'gl_account:gl_accounts(id,code,name)'
      : 'id,name,code,gl_account_id,is_active,applies_to,payment_type,'
          'gl_account:gl_accounts(id,code,name)';

  FinanceMasterRow decode(
    FinanceMasterKind kind,
    Map<String, Object?> json,
  ) {
    final rawGl = json['gl_account'];
    final glAccount = rawGl is Map<String, Object?> ? rawGl : null;
    return FinanceMasterRow(
      id: json['id'] as int,
      kind: kind,
      name: json['name'] as String,
      active: json['is_active'] as bool,
      code: json['code'] as String?,
      glAccountId: json['gl_account_id'] as int?,
      glCode: glAccount?['code'] as String?,
      appliesTo: json['applies_to'] as String?,
      paymentType: json['payment_type'] as String?,
    );
  }

  Future<ApiResult<PaginatedResult<FinanceMasterRow>>> page(
    FinanceMasterQuery query,
  ) {
    final pattern = PostgrestValue.escapeLike(query.search.trim());
    final order = query.sort.criteria.map((sort) {
      final field = switch (sort.field) {
        FinanceMasterSort.name => 'name',
        FinanceMasterSort.code => 'code',
        FinanceMasterSort.status => 'is_active',
        FinanceMasterSort.paymentType => 'payment_type',
      };
      return '$field.${sort.ascending ? 'asc' : 'desc'}.nullslast';
    }).join(',');

    return api.getPaginated(
      endpoint(query.kind),
      fromJson: (json) => decode(
        query.kind,
        json.cast<String, Object?>(),
      ),
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': fields(query.kind),
        'order': '${order.isEmpty ? 'name.asc' : order},id.asc',
        if (pattern.isNotEmpty)
          'or': '(name.ilike."*$pattern*",code.ilike."*$pattern*")',
        if (query.active != null) 'is_active': 'eq.${query.active}',
        if (query.appliesTo != null)
          'applies_to': 'eq.${query.appliesTo}',
        if (query.paymentTypeUnset) 'payment_type': 'is.null',
        if (query.paymentType != null && !query.paymentTypeUnset)
          'payment_type': 'eq.${query.paymentType}',
      },
      page: query.page,
      limit: query.pageSize,
    );
  }

  Future<ApiResult<List<FinanceGlAccount>>> glAccounts() async {
    final all = <FinanceGlAccount>[];
    var page = 1;
    while (true) {
      final response = await api.getPaginated<FinanceGlAccount>(
        gl,
        fromJson: (json) {
          final row = Map<String, Object?>.from(json);
          return FinanceGlAccount(
            row['id'] as int,
            row['code'] as String,
            row['name'] as String,
          );
        },
        parser: PaginatedParserPresets.supabase,
        queryParameters: {
          'select': 'id,code,name',
          'is_active': 'eq.true',
          'is_postable': 'eq.true',
          'order': 'code.asc,id.asc',
        },
        page: page,
        limit: 100,
      );
      if (response is ApiFailure<PaginatedResult<FinanceGlAccount>>) {
        return ApiFailure<List<FinanceGlAccount>>(response.exception);
      }
      final rows =
          (response as ApiSuccess<PaginatedResult<FinanceGlAccount>>).data;
      all.addAll(rows.items);
      if (!rows.hasNextPage) {
        return ApiSuccess<List<FinanceGlAccount>>(
          List.unmodifiable(all),
        );
      }
      page++;
    }
  }

  Future<ApiResult<FinanceMasterRow>> save(
    FinanceMasterDraft draft,
    FinanceMasterRow? original,
  ) {
    final options = Options(
      headers: {'Prefer': 'return=representation'},
    );
    final query = {
      'select': fields(draft.kind),
      if (original != null) 'id': 'eq.${original.id}',
    };

    FinanceMasterRow single(List<Object?> rows) => PostgrestValue.single(
      rows,
      (json) => decode(draft.kind, json),
      what: 'finance master',
    );

    return original == null
        ? api.post(
            endpoint(draft.kind),
            data: draft.json,
            queryParameters: query,
            options: options,
            fromJsonList: single,
          )
        : api.patch(
            endpoint(draft.kind),
            data: draft.json,
            queryParameters: query,
            options: options,
            fromJsonList: single,
          );
  }

  Future<ApiResult<FinanceMasterRow>> active(
    FinanceMasterRow row,
    bool active,
  ) => api.patch(
    endpoint(row.kind),
    data: {'is_active': active},
    queryParameters: {
      'select': fields(row.kind),
      'id': 'eq.${row.id}',
    },
    options: Options(
      headers: {'Prefer': 'return=representation'},
    ),
    fromJsonList: (rows) => PostgrestValue.single(
      rows,
      (json) => decode(row.kind, json),
      what: 'finance master',
    ),
  );

  Future<ApiResult<List<FinanceMasterRow>>> reasonsFor({
    required String appliesTo,
    String? paymentType,
  }) => api.get(
    reasons,
    queryParameters: {
      'select': fields(FinanceMasterKind.paymentReason),
      'is_active': 'eq.true',
      'applies_to': 'eq.$appliesTo',
      if (paymentType != null)
        'or': '(payment_type.is.null,payment_type.eq.$paymentType)',
      'order': 'name.asc,id.asc',
    },
    fromJsonList: (rows) => rows
        .map(
          (value) => decode(
            FinanceMasterKind.paymentReason,
            (value as Map).cast<String, Object?>(),
          ),
        )
        .toList(),
  );
}
