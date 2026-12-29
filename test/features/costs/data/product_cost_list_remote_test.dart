import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/foundation/product_line/product_cost_measure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/costs/data/product_cost_list_remote.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';

class _Api extends Fake implements IApiClient {
  int calls = 0;
  String expectedSort = 'updatedAt';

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
    expect(path.toStringPath(), '/rest/v1/rpc/get_product_cost_page_sorted');
    expect(requiresAuth, isTrue);
    expect(data, {
      'p_search': 'Model',
      'p_currency': 3,
      'p_offset': 25,
      'p_limit': 25,
      'p_ascending': false,
      'p_sort': expectedSort,
    });
    return ApiSuccess(
      fromJson!({
        'total_count': 27,
        'items': [
          {
            'product_id': 9,
            'product_name': 'Model',
            'rollups': [
              {
                'measure': 'average_cost',
                'currency_id': 3,
                'currency_code': 'EUR',
                'minimum': '8.25',
                'maximum': '10',
                'distinct_count': 2,
                'missing_count': 0,
                'variant_count': 2,
                'variant_ids': [31, 32],
              },
            ],
          },
        ],
      }),
    );
  }
}

void main() {
  test('product name sort is requested before offset pagination', () async {
    final api = _Api()..expectedSort = 'productName';
    final remote = ProductCostListRemote(api);
    expect(
      (await remote.page(
        const CostsQuery(
          page: 2,
          search: ' Model ',
          currencyId: 3,
          sort: 'product_name',
        ),
      )).isRight(),
      isTrue,
    );
    expect(
      (await remote.page(const CostsQuery(sort: 'average_cost'))).isLeft(),
      isTrue,
    );
    expect(api.calls, 1);
  });
  test(
    'pages complete products without requesting their variant details',
    () async {
      final api = _Api();
      final remote = ProductCostListRemote(api);
      final result = await remote.page(
        const CostsQuery(page: 2, search: ' Model ', currencyId: 3),
      );
      final page = result.getOrElse(
        () => throw StateError('Expected cost page'),
      );
      expect(api.calls, 1);
      expect(page.totalCount, 27);
      expect(page.totalPages, 2);
      final row = page.items.single;
      expect(row.id, 9);
      expect(row.measures.single.kind, ProductCostMeasureKind.average);
      expect(row.measures.single.minimum.toString(), '8.25');
      expect(row.measures.single.currencyCode, 'EUR');
      expect(row.measures.single.variantIds, {31, 32});
    },
  );
}
