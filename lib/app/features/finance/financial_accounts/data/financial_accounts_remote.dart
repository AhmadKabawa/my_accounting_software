import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_account_mapping.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_account_queries.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';

class FinancialAccountsRemote {
  const FinancialAccountsRemote(this.api);
  final IApiClient api;
  static const _accounts = AppEndpoint('/rest/v1/financial_accounts');
  static const _balances = AppEndpoint('/rest/v1/v_financial_account_balances');
  static const _bank = AppEndpoint('/rest/v1/bank_accounts');
  static const _cash = AppEndpoint('/rest/v1/cashbox_accounts');
  static const _gl = AppEndpoint('/rest/v1/gl_accounts');

  Future<ApiResult<PaginatedResult<T>>> _page<T>(
    AppEndpoint endpoint,
    T Function(Map<String, Object?>) decode,
    Map<String, Object?> filters,
    int page,
    int size,
  ) => api.getPaginated<T>(
    endpoint,
    fromJson: decode,
    parser: PaginatedParserPresets.supabase,
    queryParameters: filters,
    page: page,
    limit: size,
  );

  Future<ApiResult<PaginatedResult<FinancialAccount>>> accounts(
    FinancialAccountQuery query,
  ) => _page(
    _accounts, FinancialAccountMapping.account,
    FinancialAccountQueries.accounts(query), query.page, query.pageSize,
  );

  Future<ApiResult<PaginatedResult<FinancialAccountBalance>>> balances(
    List<int> ids, int page,
  ) => _page(
    _balances, FinancialAccountMapping.balance,
    {
      'select': FinancialAccountQueries.balanceFields,
      'financial_account_id': 'in.(${ids.join(',')})',
      'order': 'financial_account_id.asc',
    },
    page, 100,
  );

  Future<ApiResult<PaginatedResult<FinancialSource>>> sources(
    FinancialAccountType type, String search, int page, List<int>? branchIds, {
    int? id,
  }) => _page(
    type == FinancialAccountType.cash ? _cash : _bank,
    (json) => FinancialAccountMapping.source(type, json),
    FinancialAccountQueries.sources(type, search, branchIds, id: id),
    page, id == null ? 25 : 1,
  );

  Future<ApiResult<PaginatedResult<FinancialReference>>> glAccounts(
    String search, int page, {int? id}
  ) => _page(
    _gl, FinancialAccountMapping.reference,
    FinancialAccountQueries.glAccounts(search, id: id),
    page, id == null ? 25 : 1,
  );

  Future<ApiResult<FinancialAccount>> _write(
    Map<String, Object?> body,
    Map<String, Object?>? filter,
  ) {
    final query = {'select': FinancialAccountQueries.fields, ...?filter};
    final options = Options(headers: {'Prefer': 'return=representation'});
    FinancialAccount decode(List<Object?> rows) => PostgrestValue.single(
      rows, FinancialAccountMapping.account, what: 'financial account',
    );
    return filter == null
        ? api.post<FinancialAccount>(
            _accounts, data: body, queryParameters: query,
            options: options, fromJsonList: decode,
          )
        : api.patch<FinancialAccount>(
            _accounts, data: body, queryParameters: query,
            options: options, fromJsonList: decode,
          );
  }

  Future<ApiResult<FinancialAccount>> save(
    FinancialAccountDraft draft, FinancialAccount? original,
  ) => _write(
    FinancialAccountMapping.body(draft, create: original == null),
    original == null ? null : FinancialAccountQueries.sourceScope(original),
  );

  Future<ApiResult<FinancialAccount>> setActive(
    FinancialAccount row, bool active,
  ) => _write(
    {'is_active': active}, FinancialAccountQueries.sourceScope(row),
  );
}

