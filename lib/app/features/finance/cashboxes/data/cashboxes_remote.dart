import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashbox_mapping.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashbox_queries.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';

class CashboxesRemote {
  const CashboxesRemote(this.api);
  final IApiClient api;
  static const _cashboxes = AppEndpoint('/rest/v1/cashboxes');
  static const _accounts = AppEndpoint('/rest/v1/cashbox_accounts');
  static const _branches = AppEndpoint('/rest/v1/branches');
  static const _currencies = AppEndpoint('/rest/v1/currencies');

  Future<ApiResult<PaginatedResult<T>>> _page<T>(
    AppEndpoint endpoint,
    T Function(Map<String, Object?>) decode,
    Map<String, Object?> filters,
    CashboxQuery query,
  ) => api.getPaginated<T>(
    endpoint,
    fromJson: decode,
    parser: PaginatedParserPresets.supabase,
    queryParameters: filters,
    page: query.page,
    limit: query.pageSize,
  );

  Future<ApiResult<PaginatedResult<Cashbox>>> byId(int id) => _page(
    _cashboxes, CashboxMapping.cashbox,
    {'select': CashboxQueries.fields, 'id': 'eq.$id'},
    const CashboxQuery(pageSize: 1),
  );

  Future<ApiResult<PaginatedResult<Cashbox>>> cashboxes(CashboxQuery query) =>
      _page(_cashboxes, CashboxMapping.cashbox,
        CashboxQueries.rows(query), query);

  Future<ApiResult<PaginatedResult<CashboxCurrency>>> currencies(
    int cashboxId,
    CashboxQuery query,
  ) => _page(
    _accounts,
    CashboxMapping.currency,
    CashboxQueries.rows(query, cashboxId: cashboxId),
    query,
  );

  Future<ApiResult<PaginatedResult<CashboxReference>>> references(
    CashboxReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  }) => _page(
    kind == CashboxReferenceKind.branch ? _branches : _currencies,
    CashboxMapping.reference,
    CashboxQueries.references(search, branchIds: branchIds),
    CashboxQuery(search: search, page: page, pageSize: 1000),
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
        PostgrestValue.single(rows, decode, what: 'cashbox record');
    return where == null
        ? api.post<T>(
            endpoint, data: body, queryParameters: query,
            options: options, fromJsonList: parse,
          )
        : api.patch<T>(
            endpoint, data: body, queryParameters: query,
            options: options, fromJsonList: parse,
          );
  }

  Future<ApiResult<Cashbox>> save(CashboxDraft draft, Cashbox? original) =>
      _write(
        _cashboxes,
        CashboxMapping.body(draft, create: original == null),
        CashboxMapping.cashbox,
        CashboxQueries.fields,
        where: original == null ? null : CashboxQueries.scope(original),
      );

  Future<ApiResult<Cashbox>> setActive(Cashbox row, bool active) => _write(
    _cashboxes, {'is_active': active}, CashboxMapping.cashbox,
    CashboxQueries.fields, where: CashboxQueries.scope(row),
  );

  Future<ApiResult<CashboxCurrency>> addCurrency(
    int cashboxId,
    int currencyId,
  ) => _write(
    _accounts, {'cashbox_id': cashboxId, 'currency_id': currencyId},
    CashboxMapping.currency, CashboxQueries.currencyFields,
  );

  Future<ApiResult<CashboxCurrency>> setCurrencyActive(
    CashboxCurrency row,
    bool active,
  ) => _write(
    _accounts, {'is_active': active}, CashboxMapping.currency,
    CashboxQueries.currencyFields, where: CashboxQueries.currencyScope(row),
  );
}

