import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_repository.dart';
import 'package:accounting_software/app/features/finance/statements/domain/party_statement.dart';
import 'package:accounting_software/app/features/finance/statements/domain/statement_access.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api extends Fake implements IApiClient {
  final requests = <Map<String, dynamic>>[];
  bool fail = false;
  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    expect(path.toStringPath(), '/rest/v1/rpc/party_statement');
    requests.add(Map<String, dynamic>.from(data as Map));
    if (fail) return ApiFailure(ApiException.notFound(errorCode: 'PGRST202'));
    return ApiSuccess(
      fromJson!({
        'currency_id': data['p_currency_id'],
        'opening': '100',
        'total_debit': '15.0001',
        'total_credit': '40',
        'closing': '75.0001',
        'movements': [
          {
            'id': 4,
            'entry_date': '2026-12-01',
            'entry_type': 'OPENING',
            'debit': '10',
            'credit': '0',
            'running': '110',
          },
          {
            'id': 2,
            'entry_date': '2026-12-05',
            'entry_type': 'OPENING',
            'debit': '0',
            'credit': '40',
            'running': '70',
          },
          {
            'id': 3,
            'entry_date': '2026-12-05',
            'entry_type': 'OPENING',
            'debit': '5.0001',
            'credit': '0',
            'running': '75.0001',
          },
        ],
      }),
    );
  }
}

void main() {
  final period = StatementPeriod(DateTime(2026, 12), DateTime(2026, 12, 31));
  test(
    'reads authoritative RPC balances and movement running values',
    () async {
      final api = _Api();
      final repo = StatementRepository(api);
      for (final currency in [1, 2]) {
        final totals = (await repo.statement(
          7,
          currency,
          period,
        )).getOrElse(() => throw StateError('failed'));
        expect(totals.opening, Money.parse('100', currency));
        expect(totals.debit, Money.parse('15.0001', currency));
        expect(totals.credit, Money.parse('40', currency));
        expect(totals.closing, Money.parse('75.0001', currency));
        expect(totals.movements.map((row) => row.entry.id), [4, 2, 3]);
        expect(totals.movements.map((row) => row.running.toPlainString()), [
          '110',
          '70',
          '75.0001',
        ]);
      }
      expect(api.requests, hasLength(2));
      expect(api.requests.first, {
        'p_party_id': 7,
        'p_currency_id': 1,
        'p_from': period.start.toUtc().toIso8601String(),
        'p_until': period.until.toUtc().toIso8601String(),
      });
    },
  );
  test('missing RPC fails closed; no raw ledger fallback', () async {
    final api = _Api()..fail = true;
    expect(
      (await StatementRepository(api).statement(7, 1, period)).isLeft(),
      isTrue,
    );
    expect(api.requests, hasLength(1));
  });
  test('running balance hidden for different sort, direction or filters', () {
    final totals = StatementRepository.decodeStatement({
      'currency_id': 1,
      'opening': '0',
      'total_debit': '0',
      'total_credit': '0',
      'closing': '0',
      'movements': [],
    });
    expect(
      totals.showRunning(sort: StatementSort.date, ascending: true),
      isTrue,
    );
    expect(
      totals.showRunning(sort: StatementSort.date, ascending: false),
      isFalse,
    );
    expect(
      totals.showRunning(sort: StatementSort.amount, ascending: true),
      isFalse,
    );
    expect(
      totals.showRunning(
        sort: StatementSort.date,
        ascending: true,
        type: 'SALE',
      ),
      isFalse,
    );
    expect(
      totals.showRunning(
        sort: StatementSort.date,
        ascending: true,
        search: 'S1',
      ),
      isFalse,
    );
  });

  test(
    'only real read permissions qualify for statement and advance actions',
    () {
      expect(
        const Permission('reports.view').covers(StatementAccess.read),
        isTrue,
      );
      expect(
        const Permission('balance.adjust').covers(StatementAccess.read),
        isFalse,
      );
      expect(
        const Permission('reports.view').covers(StatementAccess.applyAdvance),
        isFalse,
      );
      expect(
        const Permission(
          'finance.payments',
        ).covers(StatementAccess.applyAdvance),
        isTrue,
      );
    },
  );
}
