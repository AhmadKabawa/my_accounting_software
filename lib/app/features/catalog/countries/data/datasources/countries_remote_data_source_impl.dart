import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/catalog/countries/data/countries_endpoint.dart';
import 'package:accounting_software/app/features/catalog/countries/data/datasources/countries_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/countries/data/models/country_model.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_draft.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';

class CountriesRemoteDataSourceImpl implements CountriesRemoteDataSource {
  const CountriesRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  @override
  Future<ApiResult<PaginatedResult<CountryModel>>> getCountries(
    CountryListQuery query,
  ) {
    final term = PostgrestValue.escapeFilter(query.search.trim());
    return _api.getPaginated<CountryModel>(
      CountriesEndpoint.collection,
      fromJson: CountryModel.fromJson,
      page: query.page,
      limit: query.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': CountriesEndpoint.select,
        'order':
            '${query.sort.name}.${query.ascending ? 'asc' : 'desc'},id.asc',
        if (term.isNotEmpty)
          'or': '(name.ilike."*$term*",code.ilike."*$term*")',
        if (query.status == CountryStatusFilter.active) 'is_active': 'eq.true',
        if (query.status == CountryStatusFilter.inactive)
          'is_active': 'eq.false',
      },
    );
  }

  @override
  Future<ApiResult<CountryModel>> createCountry(CountryDraft draft) =>
      _api.post<CountryModel>(
        CountriesEndpoint.collection,
        data: _draftJson(draft, create: true),
        options: Options(headers: {'Prefer': 'return=representation'}),
        fromJsonList: _single,
      );

  @override
  Future<ApiResult<CountryModel>> updateCountry({
    required int id,
    required CountryDraft draft,
  }) => _api.patch<CountryModel>(
    CountriesEndpoint.collection,
    queryParameters: {'id': 'eq.$id'},
    data: _draftJson(draft),
    options: Options(headers: {'Prefer': 'return=representation'}),
    fromJsonList: _single,
  );

  @override
  Future<ApiResult<Unit>> deleteCountry(int id) => _api.delete(
    CountriesEndpoint.collection,
    queryParameters: {'id': 'eq.$id'},
    options: Options(headers: {'Prefer': 'return=minimal'}),
  );

  @override
  Future<ApiResult<Unit>> setCountryActive({
    required int id,
    required bool isActive,
  }) => _api.patch<Unit>(
    CountriesEndpoint.collection,
    queryParameters: {'id': 'eq.$id'},
    data: {'is_active': isActive},
    options: Options(headers: {'Prefer': 'return=minimal'}),
    fromJson: (_) => unit,
  );

  CountryModel _single(List<dynamic> rows) =>
      PostgrestValue.single(rows, CountryModel.fromJson, what: 'country');

  Map<String, Object?> _draftJson(CountryDraft draft, {bool create = false}) =>
      {
        'name': draft.name.trim(),
        'code': draft.code.trim().toUpperCase(),
        if (create) 'is_active': draft.isActive ?? true,
        if (!create && draft.isActive != null) 'is_active': draft.isActive,
      };
}
