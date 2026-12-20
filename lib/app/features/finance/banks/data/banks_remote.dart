import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/banks/data/bank_mapping.dart';
import 'package:accounting_software/app/features/finance/banks/data/bank_queries.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';

class BanksRemote {
  const BanksRemote(this.api);
  final IApiClient api;
  static const _banks = AppEndpoint('/rest/v1/banks');
  static const _accounts = AppEndpoint('/rest/v1/bank_accounts');
  static const _branches = AppEndpoint('/rest/v1/branches');
  static const _currencies = AppEndpoint('/rest/v1/currencies');

  Future<ApiResult<PaginatedResult<T>>> _page<T>(
    AppEndpoint endpoint,
    T Function(Map<String, Object?>) decode,
    Map<String, Object?> filters,
    BankQuery query,
  ) => api.getPaginated<T>(
    endpoint,
    fromJson: decode,
    parser: PaginatedParserPresets.supabase,
    queryParameters: filters,
    page: query.page,
    limit: query.pageSize,
  );

  Future<ApiResult<PaginatedResult<Bank>>> byId(int id) => _page(
    _banks, BankMapping.bank,
    {'select': BankQueries.bankFields, 'id': 'eq.$id'},
    const BankQuery(pageSize: 1),
  );

  Future<ApiResult<PaginatedResult<Bank>>> banks(BankQuery query) =>
      _page(_banks, BankMapping.bank, BankQueries.rows(query), query);

  Future<ApiResult<PaginatedResult<BankAccount>>> accounts(
    int bankId,
    BankQuery query,
  ) => _page(
    _accounts,
    BankMapping.account,
    BankQueries.rows(query, bankId: bankId),
    query,
  );

  Future<ApiResult<PaginatedResult<BankReference>>> references(
    BankReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  }) => _page(
    kind == BankReferenceKind.branch ? _branches : _currencies,
    BankMapping.reference,
    BankQueries.references(search, branchIds: branchIds),
    BankQuery(search: search, page: page),
  );

  Future<ApiResult<T>> _write<T>(
    AppEndpoint endpoint,
    Map<String, Object?> body,
    T Function(Map<String, Object?>) decode,
    String select, {
    Map<String, Object?>? where,
  }) {
    final options = Options(headers: {'Prefer': 'return=representation'});
    final query = {'select': select, ...?where};
    T parse(List<Object?> rows) =>
        PostgrestValue.single(rows, decode, what: 'bank record');
    return where == null
        ? api.post<T>(
            endpoint,
            data: body,
            queryParameters: query,
            options: options,
            fromJsonList: parse,
          )
        : api.patch<T>(
            endpoint,
            data: body,
            queryParameters: query,
            options: options,
            fromJsonList: parse,
          );
  }

  Future<ApiResult<Bank>> saveBank(BankDraft draft, int? id) => _write(
    _banks,
    BankMapping.bankBody(draft),
    BankMapping.bank,
    BankQueries.bankFields,
    where: id == null ? null : {'id': 'eq.$id'},
  );

  Future<ApiResult<Bank>> setBankActive(Bank bank, bool active) => _write(
    _banks,
    {'is_active': active},
    BankMapping.bank,
    BankQueries.bankFields,
    where: {'id': 'eq.${bank.id}'},
  );

  Future<ApiResult<BankAccount>> saveAccount(
    BankAccountDraft draft,
    BankAccount? original,
  ) => _write(
    _accounts,
    BankMapping.accountBody(draft, create: original == null),
    BankMapping.account,
    BankQueries.accountFields,
    where: original == null ? null : BankQueries.accountScope(original),
  );

  Future<ApiResult<BankAccount>> setAccountActive(
    BankAccount account,
    bool active,
  ) => _write(
    _accounts,
    {'is_active': active},
    BankMapping.account,
    BankQueries.accountFields,
    where: BankQueries.accountScope(account),
  );
}

