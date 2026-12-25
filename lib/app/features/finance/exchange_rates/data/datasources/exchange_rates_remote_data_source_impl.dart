import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/exchange_rates_endpoint.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/datasources/exchange_rates_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/models/exchange_rate_model.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';

class ExchangeRatesRemoteDataSourceImpl
    implements ExchangeRatesRemoteDataSource {
  const ExchangeRatesRemoteDataSourceImpl(this._api);
  final IApiClient _api;
  @override
  Future<ApiResult<PaginatedResult<ExchangeRateModel>>> getRates(
    ExchangeRateListQuery q,
  ) {
    final term = PostgrestValue.escapeLike(q.search.trim());
    final from = q.dateFrom == null
        ? null
        : DateTime.utc(
            q.dateFrom!.year,
            q.dateFrom!.month,
            q.dateFrom!.day,
          ).toIso8601String();
    final to = q.dateTo == null
        ? null
        : DateTime.utc(
            q.dateTo!.year,
            q.dateTo!.month,
            q.dateTo!.day,
            23,
            59,
            59,
            999,
          ).toIso8601String();
    return _api.getPaginated(
      ExchangeRatesEndpoint.collection,
      fromJson: ExchangeRateModel.fromJson,
      page: q.page,
      limit: q.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': ExchangeRatesEndpoint.select,
        'order':
            '${q.sortField.column}.${q.sortAscending ? 'asc' : 'desc'},id.desc',
        if (term.isNotEmpty)
          'or': '(note.ilike."*$term*",source.ilike."*$term*")',
        if (q.fromCurrencyId != null)
          'from_currency_id': 'eq.${q.fromCurrencyId}',
        if (q.toCurrencyId != null) 'to_currency_id': 'eq.${q.toCurrencyId}',
        if (q.source != ExchangeRateSourceFilter.all)
          'source': 'eq.${q.source.name}',
        if (q.approval == ExchangeRateApprovalFilter.approved)
          'is_approved': 'eq.true',
        if (q.approval == ExchangeRateApprovalFilter.pending)
          'is_approved': 'eq.false',
        if (from != null && to != null)
          'and': '(rate_date.gte.$from,rate_date.lte.$to)',
        if (from != null && to == null) 'rate_date': 'gte.$from',
        if (to != null && from == null) 'rate_date': 'lte.$to',
      },
    );
  }

  @override
  Future<ApiResult<List<ExchangeRateModel>>> getLatestApproved() => _api.get(
    ExchangeRatesEndpoint.latest,
    queryParameters: {
      'select': ExchangeRatesEndpoint.select,
      'order': 'rate_date.desc,id.desc',
    },
    fromJsonList: (rows) => rows
        .map((r) => ExchangeRateModel.fromJson(r as Map<String, dynamic>))
        .toList(),
  );
  @override
  Future<ApiResult<ExchangeRateModel>> create(ExchangeRateDraft d) => _api.post(
    ExchangeRatesEndpoint.collection,
    data: {
      'from_currency_id': d.fromCurrencyId,
      'to_currency_id': d.toCurrencyId,
      'rate': d.bookQuote,
      'buy_quote': d.buyQuote,
      'sell_quote': d.sellQuote,
      'book_quote': d.bookQuote,
      'rate_date': d.rateDate,
      'source': d.source,
      'note': PostgrestValue.nullableTrim(d.note),
      'is_approved': d.isApproved,
    },
    options: Options(headers: {'Prefer': 'return=representation'}),
    fromJsonList: (rows) => PostgrestValue.single(
      rows,
      ExchangeRateModel.fromJson,
      what: 'exchange rate',
    ),
  );
  @override
  Future<ApiResult<Unit>> setApproved(int id, bool approved) =>
      _api.patch<Unit>(
        ExchangeRatesEndpoint.collection,
        queryParameters: {'id': 'eq.$id'},
        data: {'is_approved': approved},
        options: Options(headers: {'Prefer': 'return=minimal'}),
        fromJson: (_) => unit,
      );
}
