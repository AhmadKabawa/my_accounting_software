import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../domain/adjustment_query.dart';
import '../domain/balance_adjustment.dart';

class AdjustmentRepository {
  const AdjustmentRepository(this.api);
  final IApiClient api;

  static const endpoint = AppEndpoint('/rest/v1/balance_adjustments');
  static const fields =
      'id,adjustment_number,party_id,currency_id,side,amount:amount::text,'
      'reason_id,adjustment_date,status,reversal_of_id,notes,'
      'party:parties(name),reason:payment_reasons(name),'
      'currency:currencies(code,decimal_places)';

  static BalanceAdjustment decode(Map<String, dynamic> json) {
    final currency = json['currency'] as Map;
    final currencyId = json['currency_id'] as int;
    return BalanceAdjustment(
      id: json['id'] as int,
      number: json['adjustment_number'] as String,
      partyId: json['party_id'] as int,
      partyName: (json['party'] as Map?)?['name'] as String?,
      currency: AdjustmentCurrency(
        currencyId,
        currency['code'] as String,
        currency['decimal_places'] as int,
      ),
      side: AdjustmentSide.values.byName(
        (json['side'] as String).toLowerCase(),
      ),
      amount: Money.fromRaw(json['amount'], currencyId),
      reasonId: json['reason_id'] as int,
      reason: (json['reason'] as Map?)?['name'] as String?,
      status: json['status'] as String,
      date: DateTime.parse(json['adjustment_date'] as String).toLocal(),
      notes: json['notes'] as String?,
      reversalOfId: json['reversal_of_id'] as int?,
    );
  }

  static Map<String, dynamic> parameters(
    AdjustmentQuery query, {
    bool countOnly = false,
  }) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final direction = query.ascending ? 'asc' : 'desc';
    final sort = switch (query.sort) {
      AdjustmentSort.date => 'adjustment_date.$direction',
      AdjustmentSort.number => 'adjustment_number.$direction',
      AdjustmentSort.amount => 'currency_id.asc,amount.$direction',
      AdjustmentSort.status => 'status.$direction',
    };
    final from = query.from;
    final through = query.through;
    return {
      'select':
          '${countOnly ? 'id' : fields}'
          '${term.isEmpty ? '' : ',party_search:parties()'}',
      'order': '$sort,id.asc',
      if (term.isNotEmpty) ...{
        'party_search.name': 'ilike."*$term*"',
        'or': '(adjustment_number.ilike."*$term*",party_search.not.is.null)',
      },
      if (query.partyId != null) 'party_id': 'eq.${query.partyId}',
      if (query.currencyId != null) 'currency_id': 'eq.${query.currencyId}',
      if (query.side != null) 'side': 'eq.${query.side!.name.toUpperCase()}',
      if (query.status != null) 'status': 'eq.${query.status}',
      if (from != null || through != null)
        'and':
            '(${[if (from != null) 'adjustment_date.gte.${DateTime(from.year, from.month, from.day).toUtc().toIso8601String()}', if (through != null) 'adjustment_date.lt.${DateTime(through.year, through.month, through.day + 1).toUtc().toIso8601String()}'].join(',')})',
    };
  }

  Future<Either<Failure, PaginatedResult<BalanceAdjustment>>> list(
    AdjustmentQuery query, {
    CancelToken? cancelToken,
  }) async => (await api.getPaginated(
    endpoint,
    fromJson: decode,
    queryParameters: parameters(query),
    parser: PaginatedParserPresets.supabase,
    page: query.page,
    limit: query.pageSize,
    cancelToken: cancelToken,
  )).toEither();

  Future<Either<Failure, int?>> count(
    AdjustmentQuery query, {
    CancelToken? cancelToken,
  }) async => (await api.getPaginated(
    endpoint,
    fromJson: (row) => row['id'] as int,
    queryParameters: parameters(query, countOnly: true),
    parser: PaginatedParserPresets.supabase,
    page: 1,
    limit: 1,
    cancelToken: cancelToken,
  )).toEither().map((page) => page.totalIsExact ? page.totalCount : null);

  Future<Either<Failure, BalanceAdjustment>> detail(
    int id, {
    CancelToken? cancelToken,
  }) async {
    final result = await api.get<List<BalanceAdjustment>>(
      endpoint,
      queryParameters: {'select': fields, 'id': 'eq.$id'},
      fromJsonList: (rows) =>
          rows.map((r) => decode(r as Map<String, dynamic>)).toList(),
      cancelToken: cancelToken,
    );
    return result.toEither().flatMap(
      (rows) =>
          rows.length == 1 ? Right(rows.single) : const Left(NotFoundFailure()),
    );
  }

  Future<Either<Failure, BalanceAdjustment?>> reversalFor(
    int originalId,
  ) async => (await api.get<List<BalanceAdjustment>>(
    endpoint,
    queryParameters: {'select': fields, 'reversal_of_id': 'eq.$originalId'},
    fromJsonList: (rows) =>
        rows.map((r) => decode(r as Map<String, dynamic>)).toList(),
  )).toEither().map((rows) => rows.firstOrNull);

  static Map<String, Object?> draftFields(AdjustmentDraft draft) => {
    'party_id': draft.partyId,
    'currency_id': draft.amount.currencyId,
    'side': draft.side.name.toUpperCase(),
    'amount': draft.amount.toPlainString(),
    'reason_id': draft.reasonId,
    'adjustment_date': draft.date.toUtc().toIso8601String(),
    'notes': PostgrestValue.nullableTrim(draft.notes),
  };

  Future<Either<Failure, int>> saveDraft(
    AdjustmentDraft draft, {
    int? id,
  }) async {
    if (!draft.isValid) return const Left(ValidationFailure());
    final options = Options(headers: {'Prefer': 'return=representation'});
    int readId(List<dynamic> rows) => PostgrestValue.single(
      rows,
      (row) => row['id'] as int,
      what: 'balance adjustment draft',
    );
    final result = id == null
        ? await api.post<int>(
            endpoint,
            data: draftFields(draft),
            queryParameters: {'select': 'id'},
            options: options,
            fromJsonList: readId,
          )
        : await api.patch<int>(
            endpoint,
            data: draftFields(draft),
            queryParameters: {
              'select': 'id',
              'id': 'eq.$id',
              'status': 'eq.DRAFT',
            },
            options: options,
            fromJsonList: readId,
          );
    return result.toEither();
  }

  Future<Either<Failure, Unit>> _rpc(
    String name,
    Map<String, Object?> body,
  ) async => (await api.post<Map<String, dynamic>>(
    AppEndpoint('/rest/v1/rpc/$name'),
    data: body,
    fromJson: (row) => row,
  )).toEither().map((_) => unit);

  Future<Either<Failure, Unit>> post(int id) =>
      _rpc('post_balance_adjustment', {'p_adjustment_id': id});

  Future<Either<Failure, Unit>> reverse(int id, String reason) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return Future.value(const Left(ValidationFailure()));
    return _rpc('reverse_balance_adjustment', {
      'p_adjustment_id': id,
      'p_reason': trimmed,
    });
  }
}
