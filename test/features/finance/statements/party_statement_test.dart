import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_repository.dart';
import 'package:accounting_software/app/features/finance/statements/domain/party_statement.dart';
import 'package:accounting_software/app/features/finance/statements/domain/statement_access.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Fake implements IApiClient {
  final requests = <Map<String, dynamic>>[];
  bool failLater = false;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.supabase,
    int page = 1,
    int limit = 20,
  }) async {
    final query = queryParameters!;
    requests.add(query);
    final currency = query['currency_id'] == 'eq.2' ? 2 : 1;
    final cursor = query['id'];
    if (failLater && cursor != null) return ApiFailure(ApiException.timeout());
    final rows = switch (cursor) {
      null => [
        _raw(1, currency, '2026-11-30', '100', '0'),
        _raw(2, currency, '2026-12-05', '0', '40'),
      ],
      'gt.2' => [
        _raw(3, currency, '2026-12-05', '5.0001', '0'),
        _raw(4, currency, '2026-12-01', '10', '0'),
      ],
      _ => <Map<String, dynamic>>[],
    };
    return ApiSuccess(
      PaginatedResult(
        items: rows.map(fromJson).toList(),
        totalCount: rows.length,
        currentPage: 1,
        totalPages: 1,
        totalIsExact: false,
      ),
    );
  }

  Map<String, dynamic> _raw(
    int id,
    int currency,
    String date,
    String debit,
    String credit,
  ) => {
    'id': id,
    'currency_id': currency,
    'entry_date': date,
    'entry_type': 'OPENING',
    'debit': debit,
    'credit': credit,
  };
}

void main() {
  final period = StatementPeriod(DateTime(2026, 12), DateTime(2026, 12, 31));

  test(
    'reads every keyset page through period end for each currency',
    () async {
      final api = _Api();
      final repository = StatementRepository(api);
      for (final currency in [1, 2]) {
        final result = await repository.statement(7, currency, period);
        final totals = result.fold(
          (f) => throw StateError('read failed'),
          (t) => t,
        );
        expect(totals.opening, Money.parse('100', currency));
        expect(totals.debit, Money.parse('15.0001', currency));
        expect(totals.credit, Money.parse('40', currency));
        expect(totals.closing, Money.parse('75.0001', currency));
        expect(totals.movements.map((r) => r.entry.id), [4, 2, 3]);
        expect(totals.movements.map((r) => r.running), [
          Money.parse('110', currency),
          Money.parse('70', currency),
          Money.parse('75.0001', currency),
        ]);
      }
      expect(api.requests.map((r) => r['id']), [
        null,
        'gt.2',
        'gt.4',
        null,
        'gt.2',
        'gt.4',
      ]);
      expect(api.requests.every((r) => r['party_id'] == 'eq.7'), isTrue);
      expect(
        api.requests.every(
          (r) =>
              r['entry_date'] == 'lt.${period.until.toUtc().toIso8601String()}',
        ),
        isTrue,
      );
      expect(api.requests.every((r) => !r.containsKey('entry_type')), isTrue);
    },
  );

  test('later-page failure never publishes partial balance', () async {
    final api = _Api()..failLater = true;
    expect(
      (await StatementRepository(api).statement(7, 1, period)).isLeft(),
      isTrue,
    );
  });

  test('running balance hidden for different sort, direction or filters', () {
    final totals = StatementTotals.calculate(
      currencyId: 1,
      period: period,
      entries: [],
    );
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
