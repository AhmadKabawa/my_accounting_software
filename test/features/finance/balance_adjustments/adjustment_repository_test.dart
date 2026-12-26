import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_repository.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/balance_adjustment.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Fake implements IApiClient {
  final requests = <(String, String, Object?, Map<String, dynamic>?)>[];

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
    requests.add(('POST', path.toStringPath(), data, queryParameters));
    if (fromJsonList != null) {
      return ApiSuccess(
        fromJsonList([
          {'id': 81},
        ]),
      );
    }
    return ApiSuccess(fromJson!({'adjustment_id': 81}));
  }

  @override
  Future<ApiResult<T>> patch<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    requests.add(('PATCH', path.toStringPath(), data, queryParameters));
    return ApiSuccess(
      fromJsonList!([
        {'id': 81},
      ]),
    );
  }
}

void main() {
  final draft = AdjustmentDraft(
    partyId: 7,
    amount: Money.parse('0.1234', 1),
    side: AdjustmentSide.debit,
    reasonId: 4,
    date: DateTime(2026, 12, 26),
  );

  test('creation and update only mutate draft fields, not status', () async {
    final api = _Api();
    final repository = AdjustmentRepository(api);
    expect(
      (await repository.saveDraft(draft)).fold((_) => null, (id) => id),
      81,
    );
    expect((await repository.saveDraft(draft, id: 81)).isRight(), isTrue);
    expect(api.requests.map((r) => r.$1), ['POST', 'PATCH']);
    for (final request in api.requests) {
      expect(request.$2, '/rest/v1/balance_adjustments');
      expect(request.$3, isNot(contains('status')));
      expect(request.$3, isNot(contains('branch_id')));
      expect((request.$3 as Map)['amount'], '0.1234');
    }
    expect(api.requests.last.$4, {
      'select': 'id',
      'id': 'eq.81',
      'status': 'eq.DRAFT',
    });
  });

  test(
    'post and reverse use RPC only; blank reversal reason never sends',
    () async {
      final api = _Api();
      final repository = AdjustmentRepository(api);
      expect((await repository.reverse(81, '   ')).isLeft(), isTrue);
      expect(api.requests, isEmpty);
      expect((await repository.post(81)).isRight(), isTrue);
      expect(
        (await repository.reverse(81, '  correction  ')).isRight(),
        isTrue,
      );
      expect(api.requests.map((r) => r.$1), ['POST', 'POST']);
      expect(api.requests.map((r) => r.$2), [
        '/rest/v1/rpc/post_balance_adjustment',
        '/rest/v1/rpc/reverse_balance_adjustment',
      ]);
      expect(api.requests.first.$3, {'p_adjustment_id': 81});
      expect(api.requests.last.$3, {
        'p_adjustment_id': 81,
        'p_reason': 'correction',
      });
      expect(api.requests.every((r) => r.$4 == null), isTrue);
    },
  );
}
