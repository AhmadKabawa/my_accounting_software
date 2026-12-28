import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import '../domain/ledger_models.dart';
import '../domain/ledger_query.dart';

class LedgerRemote {
  LedgerRemote(this.api);
  final IApiClient api;
  static const entries = AppEndpoint('/rest/v1/journal_entries');
  static const lines = AppEndpoint('/rest/v1/journal_entry_lines');
  static const periods = AppEndpoint('/rest/v1/fiscal_periods');
  static const reverseRpc = AppEndpoint('/rest/v1/rpc/reverse_journal_entry');
  static const generateRpc = AppEndpoint('/rest/v1/rpc/generate_fiscal_year');
  static const entryFields = 'id,entry_number,entry_date,fiscal_period_id,branch_id,description,source_type,source_id,status,reversal_of_id,period:fiscal_periods(name),branch:branches(name)';
  static const periodFields = 'id,name,start_date,end_date,status,closed_by,closed_at,closer:users(full_name,username)';
  static const lineFields = 'id,party_id,currency_id,debit,credit,exchange_rate,debit_base,credit_base,account:gl_accounts(code,name),party:parties(name),currency:currencies(id,code,decimal_places,rounding_method)';

  static String? _label(Map<String, dynamic> row, String relation, String field) =>
      (row[relation] as Map?)?[field] as String?;

  static JournalEntry decodeEntry(Map<String, dynamic> row) => JournalEntry(
    id: row['id'] as int, number: row['entry_number'] as String,
    date: DateTime.parse(row['entry_date'] as String),
    periodId: row['fiscal_period_id'] as int,
    periodName: _label(row, 'period', 'name'), branchId: row['branch_id'] as int?,
    branchName: _label(row, 'branch', 'name'),
    description: row['description'] as String?, sourceType: row['source_type'] as String?,
    sourceId: row['source_id'] as int?, reversalOfId: row['reversal_of_id'] as int?,
    status: JournalStatus.values.byName((row['status'] as String).toLowerCase()),
  );

  static FiscalPeriod decodePeriod(Map<String, dynamic> row) => FiscalPeriod(
    id: row['id'] as int, label: row['name'] as String,
    start: DateTime.parse(row['start_date'] as String),
    end: DateTime.parse(row['end_date'] as String),
    status: PeriodStatus.values.byName((row['status'] as String).toLowerCase()),
    closedAt: DateTime.tryParse(row['closed_at'] as String? ?? ''),
    closedByName: _label(row, 'closer', 'full_name') ?? _label(row, 'closer', 'username'),
    hasCloser: row['closed_by'] != null,
  );

  static JournalLine decodeLine(Map<String, dynamic> row) {
    final currency = row['currency'] as Map?;
    Decimal amount(String key) => Decimal.parse(row[key].toString());
    return JournalLine(
      id: row['id'] as int, currencyId: row['currency_id'] as int,
      accountCode: _label(row, 'account', 'code'),
      accountName: _label(row, 'account', 'name'),
      partyName: _label(row, 'party', 'name'), hasParty: row['party_id'] != null,
      debit: amount('debit'), credit: amount('credit'), rate: amount('exchange_rate'),
      debitBase: amount('debit_base'), creditBase: amount('credit_base'),
      currency: currency == null ? null : CurrencyDisplay(
        currencyId: currency['id'] as int, label: currency['code'] as String,
        decimalPlaces: currency['decimal_places'] as int,
        roundingMethod: MoneyRoundingMethod.fromCode(currency['rounding_method'] as String),
      ),
    );
  }

  static Map<String, dynamic> parameters(LedgerQuery q, LedgerKind kind) {
    final journal = kind == LedgerKind.journal;
    final date = journal ? 'entry_date' : 'start_date';
    final sort = switch (q.sort) {
      LedgerSort.number when journal => 'entry_number',
      LedgerSort.name when !journal => 'name',
      _ => date,
    };
    final direction = q.ascending ? 'asc' : 'desc';
    final term = PostgrestValue.escapeLike(q.search.trim());
    return {
      'select': journal ? entryFields : periodFields,
      'order': '$sort.$direction,id.asc',
      if (q.status != null) 'status': 'eq.${q.status}',
      if (term.isNotEmpty && journal) 'or': '(entry_number.ilike."*$term*",description.ilike."*$term*")',
      if (term.isNotEmpty && !journal) 'name': 'ilike."*$term*"',
      if (journal && q.periodId != null) 'fiscal_period_id': 'eq.${q.periodId}',
      if (journal && q.branchId != null) 'branch_id': q.branchId == 0 ? 'is.null' : 'eq.${q.branchId}',
      if (journal && q.source != null) 'source_type': 'eq.${q.source}',
      if (journal && (q.start != null || q.end != null)) 'and': '(${[
        if (q.start != null) '$date.gte.${ledgerDate(q.start!)}',
        if (q.end != null) '$date.lte.${ledgerDate(q.end!)}',
      ].join(',')})',
      if (!journal && q.year != null) 'and': '($date.gte.${ledgerDate(DateTime(q.year!))},$date.lt.${ledgerDate(DateTime(q.year! + 1))})',
    };
  }

  Future<ApiResult<PaginatedResult<JournalEntry>>> journals(LedgerQuery q) =>
      api.getPaginated(entries, fromJson: decodeEntry,
        queryParameters: parameters(q, LedgerKind.journal),
        parser: PaginatedParserPresets.supabase, page: q.page, limit: q.pageSize);

  Future<ApiResult<PaginatedResult<FiscalPeriod>>> fiscalPeriods(LedgerQuery q) =>
      api.getPaginated(periods, fromJson: decodePeriod,
        queryParameters: parameters(q, LedgerKind.period),
        parser: PaginatedParserPresets.supabase, page: q.page, limit: q.pageSize);

  Future<ApiResult<List<T>>> all<T>(AppEndpoint endpoint, Map<String, dynamic> params,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final result = <T>[];
    var page = 1;
    while (true) {
      final response = await api.getPaginated<T>(endpoint, fromJson: decode,
        queryParameters: params, parser: PaginatedParserPresets.supabase,
        page: page, limit: 100);
      if (response is ApiFailure<PaginatedResult<T>>) return ApiFailure(response.exception);
      final data = (response as ApiSuccess<PaginatedResult<T>>).data;
      if (!data.totalIsExact) return ApiFailure(ApiException.unknown());
      result.addAll(data.items);
      if (!data.hasNextPage) return result.length == data.totalCount
          ? ApiSuccess(List.unmodifiable(result)) : ApiFailure(ApiException.unknown());
      page++;
    }
  }

  Future<ApiResult<List<JournalEntry>>> related(String column, int id) =>
      all(entries, {'select': entryFields, column: 'eq.$id', 'order': 'id.asc'}, decodeEntry);

  Future<ApiResult<List<JournalLine>>> journalLines(int id) =>
      all(lines, {'select': lineFields, 'journal_entry_id': 'eq.$id', 'order': 'id.asc'}, decodeLine);

  Future<ApiResult<List<FiscalPeriod>>> periodOptions() =>
      all(periods, {'select': periodFields, 'order': 'start_date.desc,id.asc'}, decodePeriod);

  Future<ApiResult<List<FiscalPeriod>>> period(int id) =>
      all(periods, {'select': periodFields, 'id': 'eq.$id', 'order': 'id.asc'}, decodePeriod);

  Future<ApiResult<Unit>> reverse(int id, String reason) => api.post(
    reverseRpc, data: {'p_journal_id': id, 'p_reason': reason.trim()},
    fromJson: (_) => unit,
  );

  Future<ApiResult<int>> generateYear(int year) => api.post(
    generateRpc, data: {'p_year': year},
    fromJson: (row) => row['periods_created'] as int,
  );

  Future<ApiResult<List<FiscalPeriod>>> transition(FiscalPeriod period, PeriodStatus target) =>
      api.patch(periods, data: {'status': target.name.toUpperCase()},
        queryParameters: {'id': 'eq.${period.id}', 'status': 'eq.${period.status.name.toUpperCase()}',
          'select': periodFields},
        options: Options(headers: {'Prefer': 'return=representation'}),
        fromJsonList: (rows) => rows.map((row) => decodePeriod(row as Map<String, dynamic>)).toList());
}
