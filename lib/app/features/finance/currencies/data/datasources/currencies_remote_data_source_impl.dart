import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/currencies/data/currencies_endpoint.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/currencies/data/models/currency_model.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';

class CurrenciesRemoteDataSourceImpl implements CurrenciesRemoteDataSource {
  const CurrenciesRemoteDataSourceImpl(this._api);
  final IApiClient _api;
  @override
  Future<ApiResult<PaginatedResult<CurrencyModel>>> getCurrencies(
    CurrencyListQuery q,
  ) {
    final term = PostgrestValue.escapeLike(q.search.trim());
    return _api.getPaginated(
      CurrenciesEndpoint.collection,
      fromJson: CurrencyModel.fromJson,
      page: q.page,
      limit: q.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': CurrenciesEndpoint.select,
        'order':
            '${q.sortField.column}.${q.sortAscending ? 'asc' : 'desc'},id.asc',
        if (term.isNotEmpty)
          'or': '(code.ilike."*$term*",name.ilike."*$term*")',
        if (q.status == CurrencyStatusFilter.active) 'is_active': 'eq.true',
        if (q.status == CurrencyStatusFilter.inactive) 'is_active': 'eq.false',
        if (q.countryId != null) 'country_id': 'eq.${q.countryId}',
      },
    );
  }

  @override
  Future<ApiResult<CurrencyModel>> createCurrency(CurrencyDraft d) => _api.post(
    CurrenciesEndpoint.collection,
    data: _draft(d, create: true),
    options: Options(headers: {'Prefer': 'return=representation'}),
    fromJsonList: (rows) =>
        PostgrestValue.single(rows, CurrencyModel.fromJson, what: 'currency'),
  );
  @override
  Future<ApiResult<CurrencyModel>> updateCurrency(int id, CurrencyDraft d) =>
      _api.patch(
        CurrenciesEndpoint.collection,
        queryParameters: {'id': 'eq.$id'},
        data: _draft(d),
        options: Options(headers: {'Prefer': 'return=representation'}),
        fromJsonList: (rows) => PostgrestValue.single(
          rows,
          CurrencyModel.fromJson,
          what: 'currency',
        ),
      );
  @override
  Future<ApiResult<bool>> hasActivePriceLists(int id) => _api.get(
    CurrenciesEndpoint.priceLists,
    queryParameters: {
      'select': 'id',
      'currency_id': 'eq.$id',
      'is_active': 'eq.true',
      'limit': '1',
    },
    fromJsonList: (rows) => rows.isNotEmpty,
  );
  @override
  Future<ApiResult<Unit>> setActive(int id, bool active) => _api.patch<Unit>(
    CurrenciesEndpoint.collection,
    queryParameters: {'id': 'eq.$id'},
    data: {'is_active': active},
    options: Options(headers: {'Prefer': 'return=minimal'}),
    fromJson: (_) => unit,
  );
  Map<String, Object?> _draft(CurrencyDraft d, {bool create = false}) => {
    'name': d.name.trim(),
    'symbol': PostgrestValue.nullableTrim(d.symbol),
    'country_id': d.countryId,
    'decimal_places': d.decimalPlaces,
    'rounding_increment': d.roundingIncrement,
    'rounding_method': d.roundingMethod,
    'is_active': d.isActive,
    if (create) 'code': d.code.trim().toUpperCase(),
  };
}
