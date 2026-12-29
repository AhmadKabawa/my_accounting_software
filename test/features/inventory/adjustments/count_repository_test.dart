import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_keys.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_movement_costs.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_query.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'count_domain_test.dart' show fixtureScope;

class _Api extends Fake implements IApiClient {
  final requests = <(String, Object?)>[];
  ApiException? error;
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
    requests.add((path.toStringPath(), data));
    if (error != null) return ApiFailure(error!);
    return ApiSuccess(fromJson!({'id': 81, 'adjustment_id': 81}));
  }
}

void main() {
  test('save uses atomic RPC and preserves UUID after retry', () async {
    final api = _Api(), repo = CountRepository(_Api());
    final repository = CountRepository(api);
    final draft = CountDraft(
      uuid: CountDraft.newUuid(),
      warehouse: 1,
      date: CountDates.today(),
      initial: [
        CountLine(variantId: 1, expected: Decimal.one, counted: Decimal.zero),
      ],
    );
    expect((await repository.save(draft, fixtureScope())).isRight(), isTrue);
    expect((await repository.save(draft, fixtureScope())).isRight(), isTrue);
    expect(api.requests[0].$1, api.requests[1].$1);
    expect(api.requests[0].$2, api.requests[1].$2);
    expect(api.requests.first.$1, '/rest/v1/rpc/save_stock_adjustment');
    expect(
      (await repo.save(draft, fixtureScope(write: false))).isLeft(),
      isTrue,
    );
  });
  test(
    'stock changes return affected variants; no direct status patch',
    () async {
      final api = _Api()
        ..error = ApiException.badRequest(
          serverMessage: 'STOCK_CHANGED',
          errorCode: 'P0001',
          details: '{"variant_ids":[3,7]}',
        );
      final repository = CountRepository(api);
      final result = await repository.post(81, 1, fixtureScope());
      final failure = result.fold(
        (f) => f,
        (_) => throw StateError('expected rejection'),
      );
      expect(failure, isA<CountStockChanged>());
      expect((failure as CountStockChanged).variants, {3, 7});
      expect(api.requests.single.$1, '/rest/v1/rpc/post_stock_adjustment');
      expect(api.requests.single.$2, {'p_adjustment_id': 81});
    },
  );
  test('version conflict uses ERP22 message and stable detail', () async {
    final api = _Api()
      ..error = ApiException.badRequest(
        errorCode: 'P0001',
        serverMessage: 'ERP22',
        details: 'STOCK_ADJUSTMENT_VERSION_CONFLICT',
      );
    final result = await CountRepository(api).post(81, 1, fixtureScope());
    expect(
      result.fold((failure) => failure.messageKey, (_) => null),
      CountKeys.versionConflict,
    );
  });
  test('missing cost ERP22 includes item and variant detail', () async {
    final api = _Api()
      ..error = ApiException.erp(
        errorCode: 'ERP22',
        details: 'item_id=42;variant_id=7',
      );
    final result = await CountRepository(api).post(81, 1, fixtureScope());
    expect(
      result.fold((failure) => failure, (_) => null),
      const CountMissingCost(7),
    );
  });
  test('posted stats exclude reversals and filters precede stable sort', () {
    final p = CountRepository.parameters(
      CountQuery(
        status: 'POSTED_ORIGINAL',
        warehouse: 1,
        search: 'abc',
        reasons: const [CountReason.damage],
        from: DateTime(2026, 12, 26),
        through: DateTime(2026, 12, 26),
      ),
      [1],
    );
    expect(p['status'], 'eq.POSTED');
    expect(p['reversal_of_id'], 'is.null');
    expect(p['reason'], 'in.(DAMAGE)');
    expect(p['order'], 'adjustment_date.desc,id.asc');
    expect(p['select'], isNot(contains('unit_cost')));
    expect(p['or'], contains('notes.ilike'));
    expect(p['and'], contains('2026-12-26T21:00:00.000Z'));
  });
  test(
    'cost read is blocked before any network call for unprivileged user',
    () async {
      final repo = CountRepository(_Api());
      final result = await repo.movementCosts(
        [
          {'id': 1},
        ],
        fixtureScope(),
        1,
        () => true,
      );
      expect(result.getOrElse(() => {}), isEmpty);
    },
  );
  test(
    'reverse requires mandatory reason and original posted document',
    () async {
      final api = _Api(), repo = CountRepository(_Api());
      StockAdjustment row({int? reversal}) => StockAdjustment(
        id: 1,
        uuid: 'u',
        number: '1',
        warehouse: 1,
        date: CountDates.today(),
        reason: CountReason.countCorrection,
        status: 'POSTED',
        version: 'v',
        reversalOf: reversal,
      );
      final repository = CountRepository(api);
      expect(
        (await repository.reverse(row(), ' ', fixtureScope())).isLeft(),
        isTrue,
      );
      expect(
        (await repository.reverse(
          row(reversal: 2),
          'why',
          fixtureScope(),
        )).isLeft(),
        isTrue,
      );
      expect(
        (await repo.reverse(row(), 'why', fixtureScope(write: false))).isLeft(),
        isTrue,
      );
      expect(api.requests, isEmpty);
      expect(
        (await repository.reverse(row(), 'why', fixtureScope())).isRight(),
        isTrue,
      );
      expect(api.requests.single.$1, '/rest/v1/rpc/reverse_stock_adjustment');
    },
  );
}
