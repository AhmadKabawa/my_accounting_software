import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_final_models.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api implements IApiClient {
  Object? response;
  final responses = <String, Object>{};
  final requests = <(String, Map<String, dynamic>, bool)>[];
  String? failureCode;
  ApiException? failure;
  Map<String, dynamic>? args;
  String? endpoint;
  bool? authenticated;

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
    args = Map<String, dynamic>.from(data as Map);
    endpoint = path.toStringPath();
    authenticated = requiresAuth;
    requests.add((path.toStringPath(), args!, requiresAuth));
    if (failure != null) return ApiFailure<T>(failure!);
    if (failureCode != null) {
      return ApiFailure<T>(ApiException.notFound(errorCode: failureCode));
    }
    final body = responses[path.toStringPath()] ?? response;
    return ApiSuccess<T>(
      fromJsonList != null
          ? fromJsonList(body as List<dynamic>)
          : fromJson!(body as Map<String, dynamic>),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('held warnings keep both authenticated RPCs and precise prices', () async {
    const read = '/rest/v1/rpc/pos_read_draft';
    const prices = '/rest/v1/rpc/get_draft_price_warnings';
    final api = _Api();
    api.responses.addAll({
      read: {
        'id': 42,
        'items': [
          {'variant_id': 9, 'product_name': 'First label', 'sku': 'FIRST'},
          {'variant_id': 9, 'product_name': 'Second label'},
          {'variant_id': 14, 'sku': 'SKU-14'},
        ],
      },
      prices: [
        {
          'variant_id': 9,
          'price_currency_id': 3,
          'locked_price': '1234567890123456.12345',
          'current_price': '1234567890123456.12346',
        },
        {
          'variant_id': 14,
          'price_currency_id': 4,
          'locked_price': '2.5',
          'current_price': null,
        },
        {
          'variant_id': 27,
          'price_currency_id': 4,
          'locked_price': '0',
          'current_price': '2',
        },
      ],
    });

    final warnings = await PosRepository(api).heldDraftPriceWarnings(8, 'draft');
    expect(api.requests.map((request) => request.$1), [read, prices]);
    expect(api.requests.first.$2, {'p_session': 8, 'p_uuid': 'draft'});
    expect(api.requests.last.$2, {'p_sale_id': 42});
    expect(api.requests.every((request) => request.$3), isTrue);
    expect(warnings.map((w) => w.productName), ['First label', 'SKU-14', null]);
    expect(warnings.first.lockedPrice.amount,
        Decimal.parse('1234567890123456.12345'));
    expect(warnings.first.currentPrice!.amount,
        Decimal.parse('1234567890123456.12346'));
    expect(warnings.first.lockedPrice.currencyId, 3);
    expect(warnings[1].lockedPrice.currencyId, 4);
    expect(warnings[1].currentPrice, isNull);
  });

  test('held warnings stop before a second RPC on draft denial', () async {
    final api = _Api()..failure = ApiException.erp(errorCode: 'ERP16');
    await expectLater(
      PosRepository(api).heldDraftPriceWarnings(8, 'draft'),
      throwsA(isA<PermissionFailure>()),
    );
    expect(api.requests.map((request) => request.$1), [
      '/rest/v1/rpc/pos_read_draft',
    ]);
  });

  test('malformed held warning money stays a read failure', () async {
    final api = _Api();
    api.responses.addAll({
      '/rest/v1/rpc/pos_read_draft': {
        'id': 42,
        'items': [],
      },
      '/rest/v1/rpc/get_draft_price_warnings': [
        {
          'variant_id': 9,
          'price_currency_id': 3,
          'locked_price': 'bad amount',
          'current_price': null,
        },
      ],
    });
    await expectLater(
      PosRepository(api).heldDraftPriceWarnings(8, 'draft'),
      throwsA(isA<ServerFailure>()),
    );
  });

  test('catalog sends exact contract and parses decimal text and nullable price', () async {
    final api = _Api()..response = [
      {
        'product_id': 9,
        'name': 'TEST product',
        'category_id': 3,
        'image': null,
        'price_min': '0.1234',
        'price_max': null,
        'available': '2.5',
        'variant_count': 2,
        'single_variant_id': null,
        'matched_variant_id': 42,
      },
    ];
    final products = await PosRepository(api).catalogProducts(
      1, 2, 3, query: 'scan', category: 4, onlyAvailable: false,
      sort: PosCatalogSort.bestSelling, limit: 25, offset: 50,
    );
    expect(api.args, {
      'p_terminal': 1, 'p_price_list': 2, 'p_currency': 3,
      'p_query': 'scan', 'p_category': 4, 'p_only_available': false,
      'p_sort': 'BEST_SELLING', 'p_limit': 25, 'p_offset': 50,
    });
    final product = products.single;
    expect(product.productId, 9);
    expect(product.priceMin, Decimal.parse('0.1234'));
    expect(product.priceMax, isNull);
    expect(product.available, Decimal.parse('2.5'));
    expect(product.singleVariantId, isNull);
    expect(product.matchedVariantId, 42);
  });

  test('variant and category contract keeps unavailable cells and decimal sales', () async {
    final api = _Api()..response = [
      {'variant_id': 42, 'color': 'TEST blue', 'size': 'M',
       'barcode': null, 'price': null, 'available': '0', 'image': null},
    ];
    final repository = PosRepository(api);
    final variant = (await repository.productVariants(1, 2, 3, 9)).single;
    expect(api.args, {'p_terminal': 1, 'p_price_list': 2,
      'p_currency': 3, 'p_product': 9});
    expect(variant.available, Decimal.zero);
    expect(variant.price, isNull);
    api.response = [
      {'category_id': 4, 'name': 'TEST', 'product_count': 5, 'sold_30d': '7.5'},
    ];
    final category = (await repository.catalogCategories(1)).single;
    expect(api.args, {'p_terminal': 1});
    expect(category.productCount, 5);
    expect(category.sold30d, Decimal.parse('7.5'));
  });

  test('malformed catalog rows fail before reaching presentation', () async {
    final api = _Api()..response = [
      {'product_id': 9, 'available': 'unknown'},
    ];
    await expectLater(
      PosRepository(api).catalogProducts(1, 2, 3),
      throwsA(isA<ServerFailure>()),
    );
  });

  test('sale discount cap projects the authenticated session policy', () async {
    final api = _Api()..response = {
      'discount_cap_percent': '12.34567890123456789',
      'exceptional': true,
    };
    final repo = PosRepository(api);
    expect(await repo.saleDiscountCapPercent(8),
        Decimal.parse('12.34567890123456789'));
    expect(api.endpoint, '/rest/v1/rpc/pos_sale_policy');
    expect(api.args, {'p_session': 8});
    expect(api.authenticated, isTrue);

    api.response = {'discount_cap_percent': null};
    expect(await repo.saleDiscountCapPercent(8), isNull);
    api.response = {'discount_cap_percent': 'invalid'};
    await expectLater(repo.saleDiscountCapPercent(8),
        throwsA(isA<FormatException>()));

    api.failure = ApiException.erp(errorCode: 'ERP16');
    await expectLater(repo.saleDiscountCapPercent(8),
        throwsA(isA<PermissionFailure>()));
  });

  test('shift balances keep currency, method, account and server expected value', () async {
    final api = _Api()..response = {
      'session_id': 8, 'as_of': '2026-12-27T12:00:00Z',
      'lines': [
        {'currency_id': 3, 'currency_code': 'USD', 'account_id': 5,
         'payment_method': 'CASH', 'opening': '1234567890123456.1234',
         'receipts': '3.50', 'payouts': 2, 'change_given': '1.00',
         'expected': '1234567890123457.6235'},
        {'currency_id': 4, 'currency_code': 'EUR', 'account_id': 6,
         'payment_method': 'CARD', 'opening': '0', 'receipts': '2.50',
         'payouts': '0', 'change_given': '0', 'expected': '2.50'},
      ],
    };
    final balances = await PosRepository(api).shiftBalances(8);
    expect(api.endpoint, '/rest/v1/rpc/pos_shift_balances');
    expect(api.authenticated, isTrue);
    expect(api.args, {'p_session': 8});
    expect(balances.sessionId, 8);
    expect(balances.asOf, DateTime.utc(2026, 12, 27, 12));
    final first = balances.lines.first;
    expect(first.currencyId, 3);
    expect(first.currencyCode, 'USD');
    expect(first.accountId, 5);
    expect(first.paymentMethod, 'CASH');
    expect(first.opening, Decimal.parse('1234567890123456.1234'));
    expect(first.receipts, Decimal.parse('3.50'));
    expect(first.payouts, Decimal.fromInt(2));
    expect(first.changeGiven, Decimal.parse('1.00'));
    expect(first.expected, Decimal.parse('1234567890123457.6235'));
    expect(balances.lines.last.currencyId, 4);
    expect(balances.lines.last.currencyCode, 'EUR');
    expect(balances.lines.last.paymentMethod, 'CARD');
  });

  test('shift balance lines retain unknown payment-method fallback', () async {
    final api = _Api()..response = {
      'session_id': 8, 'lines': [
        {'currency_id': 3, 'currency_code': 'USD', 'account_id': 5,
         'payment_method': null, 'opening': '0', 'receipts': '0',
         'payouts': '0', 'change_given': '0', 'expected': '0'},
      ],
    };
    final balances = await PosRepository(api).shiftBalances(8);
    expect(balances.lines.single.paymentMethod, isNull);
  });

  test('shift balances preserve absent timestamp and empty projection', () async {
    final api = _Api()..response = {
      'session_id': 8, 'as_of': 'unknown', 'lines': [],
    };
    final repo = PosRepository(api);
    final empty = await repo.shiftBalances(8);
    expect(empty.asOf, isNull);
    expect(empty.lines, isEmpty);
    api.response = {'session_id': 8};
    final absent = await repo.shiftBalances(8);
    expect(absent.asOf, isNull);
    expect(absent.lines, isEmpty);
  });

  test('shift balances reject a wrong session before decoding its lines', () async {
    final api = _Api()..response = {
      'session_id': 9, 'lines': 'malformed',
    };
    await expectLater(
      PosRepository(api).shiftBalances(8),
      throwsA(isA<StateError>().having(
        (error) => error.message, 'message', 'Invalid shift balances projection',
      )),
    );
  });

  test('malformed balance amounts fail before the projection reaches presentation', () async {
    final api = _Api()..response = {
      'session_id': 8, 'as_of': '2026-12-27T12:00:00Z',
      'lines': [
        {'currency_id': 3, 'currency_code': 'USD', 'account_id': 5,
         'payment_method': 'CASH', 'opening': '10', 'receipts': '2',
         'payouts': '1', 'change_given': '0', 'expected': 'malformed'},
      ],
    };
    final repo = PosRepository(api);
    await expectLater(repo.shiftBalances(8), throwsA(isA<ServerFailure>()));
    api.response = {'session_id': 8, 'lines': 'malformed'};
    await expectLater(repo.shiftBalances(8), throwsA(isA<ServerFailure>()));
  });

  test('shift balances preserve server permission and network failures', () async {
    final api = _Api()..failure = ApiException.erp(errorCode: 'ERP16');
    final repo = PosRepository(api);
    await expectLater(repo.shiftBalances(8), throwsA(isA<PermissionFailure>()));
    api.failure = ApiException.noInternet();
    await expectLater(repo.shiftBalances(8), throwsA(isA<NetworkFailure>()));
  });

  test('customer credit limits stay native and trade name stays independent', () {
    final context = PosCustomerContext({
      'id': 12, 'name': 'TEST customer', 'currency_id': 1, 'balance': '4.20',
      'balances': [
        {'currency_id': 1, 'balance': '4.20', 'credit_limit': '100'},
        {'currency_id': 2, 'balance': '7', 'credit_limit': null},
      ],
      'credit_limit_currency_id': 1, 'credit_limit': '100',
    });
    expect(context.balances.first.creditLimit, Decimal.parse('100'));
    expect(context.balances.last.creditLimit, isNull);
    const receipt = PosReceiptIdentity({'trade_name': 'TEST store',
      'branch_name': 'TEST branch'});
    expect(receipt.tradeName, 'TEST store');
    expect(receipt.branchName, 'TEST branch');
  });

  test('PGRST202 maps only POS RPC to service failure, not ordinary 404', () async {
    final api = _Api()..failureCode = 'PGRST202';
    final repository = PosRepository(api);
    await expectLater(repository.shiftBalances(8), throwsA(isA<ServerFailure>()));
    await expectLater(repository.rpc('unrelated_rpc', {}),
      throwsA(isA<NotFoundFailure>()));
  });
}
