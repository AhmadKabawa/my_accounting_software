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
  String? failureCode;
  Map<String, dynamic>? args;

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
    if (failureCode != null) {
      return ApiFailure<T>(ApiException.notFound(errorCode: failureCode));
    }
    return ApiSuccess<T>(
      fromJsonList != null
          ? fromJsonList(response as List<dynamic>)
          : fromJson!(response as Map<String, dynamic>),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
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

  test('shift balances keep currency, method, account and server expected value', () async {
    final api = _Api()..response = {
      'session_id': 8, 'as_of': '2026-12-27T12:00:00Z',
      'lines': [
        {'currency_id': 3, 'currency_code': 'USD', 'account_id': 5,
         'payment_method': 'CASH', 'opening': '10.00', 'receipts': '3.50',
         'payouts': '0.50', 'change_given': '1.00', 'expected': '12.00'},
        {'currency_id': 4, 'currency_code': 'EUR', 'account_id': 6,
         'payment_method': 'CARD', 'opening': '0', 'receipts': '2.50',
         'payouts': '0', 'change_given': '0', 'expected': '2.50'},
      ],
    };
    final balances = await PosRepository(api).shiftBalances(8);
    expect(api.args, {'p_session': 8});
    expect(balances.sessionId, 8);
    expect(balances.asOf.isUtc, isTrue);
    expect(balances.lines.first.expected, Decimal.parse('12'));
    expect(balances.lines.last.currencyCode, 'EUR');
    expect(balances.lines.last.paymentMethod, 'CARD');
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
