import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/shared/data/product_rollup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api extends Fake implements IApiClient {
  final batches = <List<int>>[];
  void Function()? onRequest;
  bool missingRpc = false;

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
    expect(path.toStringPath(), '/rest/v1/rpc/get_product_rollups_with_currency');
    final ids = (data['p_product_ids'] as List).cast<int>();
    batches.add(ids);
    expect(data['p_measures'], ['price']);
    expect(data['p_branch'], 7);
    onRequest?.call();
    if (missingRpc) {
      return ApiFailure(ApiException.notFound(errorCode: 'PGRST202'));
    }
    return ApiSuccess(
      fromJsonList!([
        for (final id in ids)
          {
            'product_id': id,
            'measure': 'price',
            'currency_id': 1,
            'currency_code': 'USD',
            'price_list_id': 3,
            'minimum': '450',
            'maximum': '450',
            'distinct_count': 1,
            'missing_count': 0,
            'variant_count': 4,
            'out_of_stock_count': 0,
          },
      ]),
    );
  }
}

void main() {
  test('an undeployed rollup function returns a typed failure', () async {
    final api = _Api()..missingRpc = true;
    final session = Object();
    final repository = ProductRollupRepositoryImpl(api, session: () => session);
    final result = await repository.get(
      [1],
      {ProductRollupMeasure.price},
      branchId: 7,
    );
    expect(
      result.fold<Object>((failure) => failure, (rows) => rows),
      isA<NotFoundFailure>(),
    );
  });

  test(
    '50 products make one aggregate request, larger input is chunked',
    () async {
      final api = _Api();
      final session = Object();
      final repository = ProductRollupRepositoryImpl(
        api,
        session: () => session,
      );
      final first = await repository.get(List.generate(50, (i) => i + 1), {
        ProductRollupMeasure.price,
      }, branchId: 7);
      expect(first.getOrElse(() => []), hasLength(50));
      expect(api.batches.map((batch) => batch.length), [50]);
      expect(first.getOrElse(() => []).first.uniform, isTrue);
      expect(first.getOrElse(() => []).first.currencyCode, 'USD');
      await repository.get(List.generate(101, (i) => i + 1), {
        ProductRollupMeasure.price,
      }, branchId: 7);
      expect(api.batches.map((batch) => batch.length), [50, 50, 50, 1]);
    },
  );

  test(
    'no request without measures or session, stale access result discarded',
    () async {
      final api = _Api();
      Object? session = Object();
      final repository = ProductRollupRepositoryImpl(
        api,
        session: () => session,
      );
      await repository.get([1], {}, branchId: 7);
      expect(api.batches, isEmpty);
      api.onRequest = () => session = null;
      expect(
        (await repository.get(
          [1],
          {ProductRollupMeasure.price},
          branchId: 7,
        )).isLeft(),
        isTrue,
      );
      expect(
        (await repository.get(
          [1],
          {ProductRollupMeasure.price},
          branchId: 7,
        )).isLeft(),
        isTrue,
      );
      expect(api.batches, hasLength(1));
    },
  );
}
