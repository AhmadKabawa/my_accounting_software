import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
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
  test(
    'sales reads preserve stable identities and accept legacy payloads',
    () async {
      final api = _SalesApi();
      final repository = SalesRepositoryImpl(api);
      const item = {
        'id': 42,
        'product': 'Coat',
        'sku': 'M',
        'quantity': '2',
        'price': '10',
        'net': '20',
        'sold': '2',
        'returned': '0',
        'remaining': '2',
        'refund_price': '10',
        'refund_value': '20',
        'barcodes': ['042'],
      };

      for (final hasIdentity in [true, false]) {
        api.response = {
          'id': 11,
          'sale_id': 11,
          'branch_id': 2,
          'number': 'INV-11',
          'invoice_number': 'INV-11',
          'branch': 'Main',
          'at': '2026-12-26T10:00:00Z',
          'currency_id': 1,
          'currency': 'USD',
          'decimals': 2,
          'amount': '20',
          'payment_status': 'PAID',
          'has_return': false,
          'exchange_rate': '1',
          'subtotal': '20',
          'discount': '0',
          'tax': '0',
          'rounding': '0',
          'paid': '20',
          'cash_limit': '20',
          'previous_refund': '0',
          'rounding_method': 'HALF_UP',
          'rounding_increment': '0',
          'has_damaged_warehouse': false,
          'blocked_reasons': [],
          'can_return': true,
          'payments_hidden': false,
          'payments': [],
          'returns': [],
          'items': [
            {
              ...item,
              if (hasIdentity) 'product_id': 10,
              if (hasIdentity) 'variant_id': 20,
            },
          ],
        };

        final document = (await repository.document(
          11,
          returns: false,
        )).getOrElse(() => throw StateError('Expected invoice'));
        final context = (await repository.returnContext(
          11,
        )).getOrElse(() => throw StateError('Expected return context'));
        for (final (id, productId, variantId) in [
          (
            document.lines.single.id,
            document.lines.single.productId,
            document.lines.single.variantId,
          ),
          (
            context.lines.single.id,
            context.lines.single.productId,
            context.lines.single.variantId,
          ),
        ]) {
          expect(id, 42);
          expect(productId, hasIdentity ? 10 : null);
          expect(variantId, hasIdentity ? 20 : null);
        }
      }
    },
  );
  test(
    'quick add reads the returned active ID only when search is authorized',
    () async {
      final api = _SalesApi()..response = {'customer_id': 55, 'existing': true};
      final repository = SalesRepositoryImpl(api);
      final quickOnly = await repository.quickAddReturnCustomer(
        name: 'Entered name',
        phone: '0999',
        canRead: false,
      );
      expect(api.path, '/rest/v1/rpc/quick_add_customer');
      expect(
        quickOnly.getOrElse(() => throw StateError('Expected customer')).label,
        '0999',
      );
      expect(api.customerReads, isEmpty);

      final resolved = await repository.quickAddReturnCustomer(
        name: 'Entered name',
        phone: '0999',
        canRead: true,
      );
      expect(
        resolved.getOrElse(() => throw StateError('Expected customer')).label,
        'Canonical name',
      );
      expect(api.customerReads.single, containsPair('id', 'eq.55'));
      expect(api.customerReads.single, containsPair('is_active', 'eq.true'));
      expect(
        api.customerReads.single,
        containsPair('party.is_active', 'eq.true'),
      );

      api.customerReadFailure = ApiException.forbidden();
      final denied = await repository.quickAddReturnCustomer(
        name: 'Entered name',
        phone: '0999',
        canRead: true,
      );
      expect(
        denied.fold<Object?>((error) => error, (_) => null),
        isA<PermissionFailure>(),
      );
    },
  );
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

  final customerReads = <Map<String, dynamic>>[];
  ApiException? customerReadFailure;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool? requiresAuth = true,
    PaginatedParser? parser = PaginatedParserPresets.supabase,
    int? page = 1,
    int? limit = 20,
  }) async {
    expect(path.path, '/rest/v1/customers');
    expect(limit, 1);
    customerReads.add(queryParameters!);
    if (customerReadFailure case final error?) return ApiFailure(error);
    final customer = fromJson({
      'id': 55,
      'party': {'name': 'Canonical name', 'phone': '0999'},
    });
    return ApiSuccess(
      PaginatedResult(
        items: [customer],
        totalCount: 1,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }
}
