import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/shared/data/product_context_repository_impl.dart';

class _Api extends Fake implements IApiClient {
  int calls = 0;
  final branchRequests = <int?>[];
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
    calls++;
    expect(path.toStringPath(), '/rest/v1/rpc/get_product_context');
    final withRollups = (data as Map).containsKey('p_rollup_branch');
    if (withRollups) branchRequests.add(data['p_rollup_branch'] as int?);
    return ApiSuccess(
      fromJson!({
        'id': data['p_product'],
        'name': 'Model',
        'status': 'published',
        'model_code': 'M',
        'active_count': 1,
        'inactive_count': 0,
        'colors': [],
        'sizes': [],
        'variants': [
          {'id': 1, 'sku': 'M', 'is_active': true},
        ],
        if (withRollups)
          'rollups': [
            {
              'product_id': data['p_product'],
              'measure': 'quantity',
              'unit_id': 3,
              'total': '15.5',
              'distinct_count': 1,
              'missing_count': 0,
              'variant_count': 1,
              'out_of_stock_count': 0,
              'variant_ids': [1],
            },
          ],
      }),
    );
  }
}

void main() {
  test(
    'details returns context and scoped measurements in one request',
    () async {
      final api = _Api();
      final session = Object();
      final repository = ProductContextRepositoryImpl(
        api,
        session: () => session,
        sessionChanges: const Stream.empty(),
      );
      addTearDown(repository.dispose);

      final first = await repository.getWithRollups(1, branchId: 7);
      final model = first.getOrElse(() => throw StateError('Expected context'));
      expect(model.name, 'Model');
      expect(model.rollups.single.total.toString(), '15.5');
      expect(model.rollups.single.variantIds, {1});
      await repository.getWithRollups(1, branchId: 7);
      expect(api.calls, 1);
      await repository.getWithRollups(1, branchId: 8);
      expect(api.branchRequests, [7, 8]);
      await repository.get(1);
      expect(api.calls, 3);
    },
  );

  test(
    'dedupes context on one session, invalidates saves and access refresh',
    () async {
      final api = _Api();
      Object? session = Object();
      final changes = StreamController<Object?>.broadcast();
      final repo = ProductContextRepositoryImpl(
        api,
        session: () => session,
        sessionChanges: changes.stream,
      );
      addTearDown(repo.dispose);
      addTearDown(changes.close);
      await Future.wait([repo.get(1), repo.get(1)]);
      expect(api.calls, 1);
      await repo.get(1);
      expect(api.calls, 1);
      repo.invalidate(1);
      await repo.get(1);
      expect(api.calls, 2);
      session = null;
      expect((await repo.get(1)).isLeft(), isTrue);
      expect(api.calls, 2);
      session = Object();
      await repo.get(1);
      expect(api.calls, 3);
    },
  );
}
