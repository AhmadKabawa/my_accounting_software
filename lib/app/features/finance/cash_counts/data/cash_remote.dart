import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:dartz/dartz.dart' show Unit;
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import '../domain/cash.dart';
import '../domain/cash_query.dart';

typedef _Row = Map<String, dynamic>;

class CashRemote implements CashCountRepository {
  const CashRemote(this.api);
  final IApiClient api;
  static const _table = AppEndpoint('/rest/v1/cash_reconciliations');
  static const _fields =
      'id,name,currency_id,currency:currencies!inner(code,decimal_places,rounding_method,rounding_increment:rounding_increment::text)';
  static const _select =
      'id,count_date,status,reason,reversal_of_id,expected:expected_amount::text,counted:counted_amount::text,account:financial_accounts!inner($_fields)';
  _Row _scope(int branch) => {
    'select': _select,
    'account.type': 'eq.CASH',
    'account.branch_id': 'eq.$branch',
    'pos_session_id': 'is.null',
  };
  T _read<T>(ApiResult<T> result) =>
      result.toEither().fold((f) => throw f, (v) => v);
  CashAccount _account(_Row r) {
    final c = r['currency'] as _Row;
    return CashAccount(
      r['id'] as int,
      r['name'] as String,
      r['currency_id'] as int,
      c['code'] as String,
      MoneyRounding(
        decimalPlaces: c['decimal_places'] as int,
        method: MoneyRoundingMethod.fromCode(c['rounding_method'] as String),
        roundingIncrement: Decimal.parse(
          c['rounding_increment']?.toString() ?? '0',
        ),
      ),
    );
  }

  CashCountRecord _record(_Row r) {
    final a = _account(r['account'] as _Row);
    return CashCountRecord(
      r['id'] as int,
      a,
      DateTime.parse(r['count_date'] as String).toLocal(),
      r['status'] as String,
      Money.parse(r['expected'].toString(), a.currency),
      Money.parse(r['counted'].toString(), a.currency),
      r['reason'] as String? ?? '',
      r['reversal_of_id'] != null,
    );
  }

  @override
  Future<PaginatedResult<CashCountRecord>> list(
    CashCountQuery q,
    int? branch,
  ) async {
    if (branch == null) throw const PermissionFailure();
    return _read(
      await api.getPaginated<CashCountRecord>(
        _table,
        fromJson: _record,
        parser: PaginatedParserPresets.supabase,
        page: q.page,
        limit: q.pageSize,
        queryParameters: {
          ..._scope(branch),
          'order': q.sort == 'number'
              ? 'id.${q.ascending ? 'asc' : 'desc'}'
              : 'count_date.${q.ascending ? 'asc' : 'desc'},id.desc',
          if (q.start != null)
            'and':
                '(count_date.gte.${q.start!.toUtc().toIso8601String()},count_date.lt.${DateTime(q.end!.year, q.end!.month, q.end!.day + 1).toUtc().toIso8601String()})',
          if (q.kind != null) 'status': 'eq.${q.kind}',
          if (q.accountId != null) 'financial_account_id': 'eq.${q.accountId}',
          if (q.search.isNotEmpty)
            'account.name': 'ilike.*${PostgrestValue.escapeLike(q.search)}*',
        },
      ),
    );
  }

  @override
  Future<List<CashAccount>> accounts(int branch) async => _read(
    await api.get<List<CashAccount>>(
      const AppEndpoint('/rest/v1/financial_accounts'),
      queryParameters: {
        'select': _fields,
        'type': 'eq.CASH',
        'is_active': 'eq.true',
        'branch_id': 'eq.$branch',
        'order': 'name,id',
      },
      fromJsonList: (rows) => rows.cast<_Row>().map(_account).toList(),
    ),
  );
  @override
  Future<Money> balance(int branch, CashAccount account) async => _read(
    await api.get<Money>(
      const AppEndpoint('/rest/v1/v_financial_account_balances'),
      queryParameters: {
        'select': 'balance:balance::text',
        'financial_account_id': 'eq.${account.id}',
        'currency_id': 'eq.${account.currency}',
        'type': 'eq.CASH',
        'is_active': 'eq.true',
        'branch_id': 'eq.$branch',
      },
      fromJsonList: (rows) => Money.parse(
        (rows.single as _Row)['balance'].toString(),
        account.currency,
      ),
    ),
  );
  @override
  Future<CashCountRecord?> find(int branch, CashCountRecord row) async {
    final result = _read(
      await api.get<List<CashCountRecord>>(
        _table,
        queryParameters: {
          ..._scope(branch),
          if (row.id > 0)
            'id': 'eq.${row.id}'
          else ...{
            'financial_account_id': 'eq.${row.account.id}',
            'count_date': 'eq.${row.date.toUtc().toIso8601String()}',
            'expected_amount': 'eq.${row.expected.toPlainString()}',
            'counted_amount': 'eq.${row.counted.toPlainString()}',
          },
        },
        fromJsonList: (rows) => rows.cast<_Row>().map(_record).toList(),
      ),
    );
    return result.isEmpty ? null : result.single;
  }

  @override
  Future<void> create(CashCountRecord draft, String user) async {
    _read(
      await api.post<Unit>(
        _table,
        data: {
          'financial_account_id': draft.account.id,
          'pos_session_id': null,
          'created_by': user,
          'count_date': draft.date.toUtc().toIso8601String(),
          'status': 'DRAFT',
          'expected_amount': draft.expected.toPlainString(),
          'counted_amount': draft.counted.toPlainString(),
          'difference_amount': (draft.counted - draft.expected).toPlainString(),
          'reason': draft.reason.isEmpty ? null : draft.reason,
        },
      ),
    );
  }

  @override
  Future<void> post(int id) async {
    _read(
      await api.post<dynamic>(
        const AppEndpoint('/rest/v1/rpc/post_cash_reconciliation'),
        data: {'p_recon_id': id},
      ),
    );
  }

  @override
  Future<void> reverse(int id, String reason) async {
    _read(
      await api.post<dynamic>(
        const AppEndpoint('/rest/v1/rpc/reverse_cash_reconciliation'),
        data: {'p_id': id, 'p_reason': reason},
      ),
    );
  }
}
