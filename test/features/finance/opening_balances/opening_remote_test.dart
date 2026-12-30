import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/costs/data/opening_cost_policy_remote.dart';
import 'package:accounting_software/app/features/finance/opening_balances/data/opening_remote.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_command.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_models.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'opening_fixture.dart';

class _ReadApi extends Fake implements IApiClient {
  final posts = <String>[];
  final reads = <(String, Map<String, dynamic>?)>[];
  List<dynamic> rows = [];
  final readiness = <String, dynamic>{
    'require_cost_on_sale': 'N',
    'variants_total': 19,
    'variants_without_cost': 4,
    'variants_with_stock_without_cost': 2,
    'financial_accounts_without_opening': 3,
    'opening_stock_movements': 5,
  };

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    reads.add((path.toStringPath(), queryParameters));
    expect(requiresAuth, isTrue);
    return ApiSuccess(fromJsonList!(rows));
  }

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
    posts.add(path.toStringPath());
    if (path.toStringPath() == '/rest/v1/rpc/set_opening_cost_policy') {
      expect(data, {'p_branch': 7, 'p_enabled': false});
      expect(requiresAuth, isTrue);
      return ApiSuccess('N' as T);
    }
    expect(path.toStringPath(), '/rest/v1/rpc/opening_readiness');
    expect(data, isEmpty);
    expect(requiresAuth, isTrue);
    return ApiSuccess(fromJson!(readiness));
  }
}

void main() {
  test('opening cost policy delegates the scoped write to costs', () async {
    final api = _ReadApi();
    final remote = OpeningRemote(
      api,
      setCostPolicy: OpeningCostPolicyRemote(api).set,
    );
    await remote.policy(7, false);
    expect(api.posts, ['/rest/v1/rpc/set_opening_cost_policy']);
  });

  test(
    'readiness uses the argument-free RPC and reports a malformed response as unavailable',
    () async {
      final api = _ReadApi();
      final remote = OpeningRemote(
        api,
        setCostPolicy: OpeningCostPolicyRemote(api).set,
      );
      final result = await remote.readiness(OpeningRead());
      expect(
        result
            .getOrElse(() => throw StateError('missing'))
            .openingStockMovements,
        5,
      );
      api.readiness.remove('variants_total');
      expect((await remote.readiness(OpeningRead())).isLeft(), isTrue);
      expect(api.posts, List.filled(2, '/rest/v1/rpc/opening_readiness'));
    },
  );

  test(
    'evidence uses the complete party opening key and absence stays inconclusive',
    () async {
      final api = _ReadApi();
      final remote = OpeningRemote(
        api,
        setCostPolicy: OpeningCostPolicyRemote(api).set,
      );
      final command = OpeningParty(
        const OpeningOption(4, 'Supplier'),
        DateTime(2026, 12, 28),
        Money(Decimal.one, dollar.id),
        dollar,
        OpeningKind.supplierPayable,
      );
      expect(
        await remote.evidence(command, OpeningRead()),
        OpeningEvidence.inconclusive,
      );
      expect(api.reads.single.$1, '/rest/v1/party_ledger_entries');
      expect(api.reads.single.$2, {
        'select': 'id',
        'limit': 1,
        'party_id': 'eq.4',
        'currency_id': 'eq.7',
        'source_type': 'eq.SUPPLIER_PAYABLE',
        'entry_type': 'eq.OPENING',
      });
      api.rows = [
        {'id': 1},
      ];
      expect(
        await remote.evidence(command, OpeningRead()),
        OpeningEvidence.found,
      );
      expect(api.posts, isEmpty);
    },
  );
}
