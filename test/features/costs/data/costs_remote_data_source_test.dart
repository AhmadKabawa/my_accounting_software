import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/costs/data/costs_endpoints.dart';
import 'package:accounting_software/app/features/costs/data/costs_remote_data_source.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';

class _ApiClientFake implements IApiClient {
  List<dynamic> listResponse = const [];
  final queuedListResponses = <List<dynamic>>[];
  final requests = <({AppEndpoint path, Map<String, dynamic>? query})>[];
  final failingPaths = <AppEndpoint>{};
  Map<String, dynamic> objectResponse = const {};
  Map<String, dynamic>? lastQuery;
  dynamic lastBody;
  AppEndpoint? lastPath;
  String? lastMethod;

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
    lastMethod = 'GET';
    lastPath = path;
    lastQuery = queryParameters;
    requests.add((path: path, query: queryParameters));
    if (failingPaths.contains(path)) {
      return ApiFailure<T>(PermissionException());
    }
    final response = queuedListResponses.isEmpty
        ? listResponse
        : queuedListResponses.removeAt(0);
    final value = fromJsonList == null ? null : fromJsonList(response);
    return ApiSuccess<T>(value as T);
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
    lastMethod = 'POST';
    lastPath = path;
    lastQuery = queryParameters;
    lastBody = data;
    final value = fromJsonList != null
        ? fromJsonList(listResponse)
        : fromJson != null
        ? fromJson(objectResponse)
        : null;
    return ApiSuccess<T>(value as T);
  }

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
    lastMethod = 'GET_PAGINATED';
    lastPath = path;
    lastQuery = queryParameters;
    requests.add((path: path, query: queryParameters));
    final items = listResponse
        .map((row) => fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
    return ApiSuccess(
      PaginatedResult<T>(
        items: items,
        totalCount: items.length,
        currentPage: page,
        totalPages: 1,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _ApiClientFake api;
  late CostsRemoteDataSourceImpl source;

  setUp(() {
    api = _ApiClientFake();
    source = CostsRemoteDataSourceImpl(api);
  });

  test(
    'active currencies use active filter and parse exact currency metadata',
    () async {
      api.listResponse = [
        {
          'id': 1,
          'code': 'USD',
          'name': 'US Dollar',
          'decimal_places': 2,
          'is_base': true,
        },
      ];

      final result = await source.getActiveCurrencies();

      expect(result, isA<ApiSuccess<List<CostCurrency>>>());
      final rows = (result as ApiSuccess<List<CostCurrency>>).data;
      expect(rows.single.isBase, isTrue);
      expect(api.lastPath, CostsEndpoints.currencies);
      expect(api.lastQuery?['is_active'], 'eq.true');
      expect(api.lastQuery?['order'], 'is_base.desc,code.asc');
    },
  );

  test(
    'cost list sends server page sort search and currency filters',
    () async {
      api.queuedListResponses.addAll([
        [
          {'id': 7},
        ],
        [
          {'id': 4},
        ],
        [
          {'id': 7},
        ],
      ]);
      api.listResponse = [
        {
          'variant_id': 7,
          'currency_id': 1,
          'average_cost': '12.3400',
          'last_purchase_cost': null,
          'currencies': {'code': 'USD'},
          'product_variants': {
            'sku': 'SKU-7',
            'variant_name': 'Blue / M',
            'products': {'id': 4, 'name': 'Shirt'},
          },
        },
      ];

      final result = await source.getCosts(
        const CostsQuery(
          page: 2,
          pageSize: 25,
          sort: 'average_cost',
          ascending: true,
          search: 'Shirt',
          currencyId: 1,
        ),
      );

      expect(result, isA<ApiSuccess<PaginatedResult<CostEntry>>>());
      final page = (result as ApiSuccess<PaginatedResult<CostEntry>>).data;
      expect(page.items.single.averageCost, '12.34');
      expect(page.items.single.productName, 'Shirt');
      expect(api.lastPath, CostsEndpoints.variantCosts);
      expect(api.lastQuery?['order'], 'average_cost.asc,variant_id.asc');
      expect(api.lastQuery?['currency_id'], 'eq.1');
      expect(api.lastQuery?['variant_id'], 'in.(7)');
      expect(api.lastQuery?['select'], contains('variant_name'));
      expect(api.lastQuery?['select'], isNot(contains('colors')));
      expect(api.lastQuery?['select'], isNot(contains('sizes')));
      expect(api.requests.map((request) => request.path), [
        CostsEndpoints.productVariants,
        CostsEndpoints.products,
        CostsEndpoints.productVariants,
        CostsEndpoints.variantCosts,
      ]);
    },
  );

  test('sanitizes search text and limits it to sixty characters', () async {
    api.queuedListResponses.addAll([
      [
        {'id': 7},
      ],
      [],
      [],
    ]);
    api.listResponse = [];
    await source.getCosts(const CostsQuery(search: r'a,b(c)*%\\d'));
    expect(
      api.requests.first.query?['or'],
      '(sku.ilike.*abcd*,variant_name.ilike.*abcd*)',
    );
    expect(api.requests[1].query?['name'], 'ilike.*abcd*');
  });

  test(
    'sanitized empty search returns an empty page without querying costs',
    () async {
      final result = await source.getCosts(
        const CostsQuery(search: r',()*%\\'),
      );
      expect(
        (result as ApiSuccess<PaginatedResult<CostEntry>>).data.items,
        isEmpty,
      );
      expect(api.requests.map((request) => request.path), [
        CostsEndpoints.variantCosts,
      ]);
      expect(api.lastPath, CostsEndpoints.variantCosts);
      expect(api.lastQuery?['variant_id'], isNull);
    },
  );

  test(
    'caps combined variant ids at five hundred and exposes the hint',
    () async {
      api.queuedListResponses.addAll([
        List.generate(500, (index) => {'id': index + 1}),
        [
          {'id': 99},
        ],
        [
          {'id': 501},
        ],
      ]);
      api.listResponse = [];
      await source.getCosts(const CostsQuery(search: 'shirt'));
      expect(source.searchWasTruncated, isTrue);
      expect((api.lastQuery?['variant_id'] as String).split(',').length, 500);
    },
  );

  test(
    'history enriches visible variant names and selects currency rounding fields',
    () async {
      api.listResponse = [
        {
          'id': 1,
          'target_type': 'VARIANT',
          'target_id': 7,
          'old_cost_base': '10.00',
          'new_cost_base': '12.50',
          'input_cost': '12.50',
          'input_currency_id': 1,
          'currencies': {
            'code': 'USD',
            'decimal_places': 2,
            'rounding_increment': '0',
            'rounding_method': 'HALF_UP',
          },
          'reason': 'Correction',
          'created_at': '2026-12-01T10:00:00Z',
        },
      ];
      api.queuedListResponses.addAll([
        [
          {
            'id': 1,
            'code': 'USD',
            'name': 'US Dollar',
            'is_base': true,
            'decimal_places': 2,
            'rounding_increment': '0.01',
            'rounding_method': 'HALF_UP',
          },
        ],
        [
          {
            'id': 7,
            'sku': 'SKU-7',
            'products': {'name': 'Shirt'},
          },
        ],
      ]);

      final result = await source.getHistory(page: 1, pageSize: 20);
      final item = (result as ApiSuccess<PaginatedResult<CostAdjustment>>)
          .data
          .items
          .single;

      expect(item.targetName, 'Shirt · SKU-7');
      final historyRequest = api.requests.firstWhere(
        (request) => request.path == CostsEndpoints.adjustments,
      );
      expect(historyRequest.query?['select'], contains('rounding_increment'));
      expect(historyRequest.query?['select'], isNot(contains('created_by')));
      expect(item.baseCurrencyRoundingIncrement, '0.01');
    },
  );

  test(
    'history name lookup failure falls back to target id without failing page',
    () async {
      api.listResponse = [
        {
          'id': 2,
          'target_type': 'VARIANT',
          'target_id': 88,
          'old_cost_base': null,
          'new_cost_base': '2.00',
          'input_cost': '2.00',
          'input_currency_id': 1,
          'currencies': {'code': 'USD'},
          'reason': 'Correction',
          'created_at': '2026-12-01T10:00:00Z',
        },
      ];
      api.queuedListResponses.addAll([
        [
          {
            'id': 1,
            'code': 'USD',
            'name': 'US Dollar',
            'is_base': true,
            'decimal_places': 2,
            'rounding_increment': '0',
            'rounding_method': 'HALF_UP',
          },
        ],
      ]);
      api.failingPaths.add(CostsEndpoints.productVariants);

      final result = await source.getHistory(page: 1, pageSize: 20);
      final item = (result as ApiSuccess<PaginatedResult<CostAdjustment>>)
          .data
          .items
          .single;

      expect(item.targetName, '#88');
    },
  );

  test('preview RPC sends only the documented arguments', () async {
    api.listResponse = [
      {
        'variant_id': 7,
        'quantity_on_hand': '3',
        'old_average_cost': '10.00',
        'new_average_cost': '12.00',
        'valuation_delta': '6.00',
      },
    ];

    await source.previewChange(variantIds: [7, 8], newCost: '12.00');

    expect(api.lastMethod, 'POST');
    expect(api.lastPath, CostsEndpoints.previewCostChange);
    expect(api.lastBody, {
      'p_variant_ids': [7, 8],
      'p_new_cost': '12.00',
    });
  });

  test('variant and model changes use RPCs and trim the reason', () async {
    await source.setVariantCost(
      variantId: 7,
      cost: '12.50',
      currencyId: 1,
      reason: '  correction  ',
    );
    expect(api.lastPath, CostsEndpoints.setVariantCost);
    expect(api.lastBody, {
      'p_variant': 7,
      'p_cost': '12.50',
      'p_currency': 1,
      'p_reason': 'correction',
    });

    await source.setModelCost(
      productId: 4,
      cost: '8.75',
      currencyId: 1,
      reason: '  model update  ',
    );
    expect(api.lastPath, CostsEndpoints.setModelCost);
    expect(api.lastBody, {
      'p_product': 4,
      'p_cost': '8.75',
      'p_currency': 1,
      'p_reason': 'model update',
    });
  });

  test(
    'history end date includes the complete selected calendar day',
    () async {
      final endDate = DateTime.utc(2026, 12, 17, 21);

      await source.getHistory(
        page: 1,
        pageSize: 20,
        from: DateTime.utc(2026, 12, 1),
        to: endDate,
      );

      final historyRequest = api.requests.firstWhere(
        (request) => request.path == CostsEndpoints.adjustments,
      );
      expect(
        historyRequest.query?['and'],
        '(created_at.lt.2026-12-18T21:00:00.000Z)',
      );
    },
  );

  test(
    'model variant lookup includes all product variants independent of cost rows',
    () async {
      api.listResponse = [
        {'id': 7},
        {'id': '8'},
        {'id': null},
      ];

      final result = await source.getProductVariantIds(4);

      expect((result as ApiSuccess<List<int>>).data, [7, 8]);
      expect(api.lastPath, CostsEndpoints.productVariants);
      expect(api.lastQuery?['product_id'], 'eq.4');
      expect(api.lastQuery?['select'], 'id');
    },
  );
}
