import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/sales/data/sales_json.dart';
import 'package:accounting_software/app/features/sales/data/sales_repository_impl.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';

void main() {
  test(
    'search sends the selected tab, filters and stable server page',
    () async {
      final api = _SalesApi();
      final repository = SalesRepositoryImpl(api);
      final start = DateTime(2026, 12, 26);
      final query = SalesQuery(
        returns: false,
        pageSize: 20,
        page: 3,
        search: 'INV-1234',
        sort: SalesSort.amount,
        filters: const {SalesFilter.customer: (id: '3', label: 'Customer')},
        from: start,
        to: start,
      );
      final result = await repository.search(query);
      expect(api.path, '/rest/v1/rpc/get_sales_history');
      expect(api.payload, {
        'p_query': {
          'returns': false,
          'search': 'INV-1234',
          'offset': 40,
          'limit': 20,
          'sort': 'amount',
          'ascending': false,
          'customer_id': '3',
          'from': '2026-12-25T21:00:00.000Z',
          'until': '2026-12-26T21:00:00.000Z',
        },
      });
      final page = result.getOrElse(
        () => throw StateError('Expected list result'),
      );
      expect(page.page.currentPage, 3);
      expect(page.page.totalPages, 4);
      expect(page.secondaryCount, 2);
    },
  );

  test('an empty document envelope is mapped to a missing record', () async {
    final api = _SalesApi()..response = {};
    final result = await SalesRepositoryImpl(api).document(11, returns: false);
    expect(api.path, '/rest/v1/rpc/get_sales_history_document');
    expect(
      result.fold<Object?>((failure) => failure, (_) => null),
      isA<NotFoundFailure>(),
    );
  });
}

class _SalesApi extends Fake implements IApiClient {
  String? path;
  Object? payload;
  SalesJson response = {'rows': [], 'count': 61, 'secondary_count': 2};

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    this.path = path.toStringPath();
    payload = data;
    return ApiSuccess(fromJson!(response));
  }
}
