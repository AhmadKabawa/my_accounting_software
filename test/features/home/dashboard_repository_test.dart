import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/home/data/dashboard_repository_impl.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';

class _Api extends Fake implements IApiClient {
  var rows = <Map<String, dynamic>>[
    {'id': 1},
  ];
  List<Map<String, dynamic>>? currencies;
  Map<String, dynamic>? salesFilters;
  int? total;
  bool exact = true;
  bool fail = false;
  String? path;
  Map<String, dynamic>? filters;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint endpoint, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.supabase,
    int page = 1,
    int limit = 20,
  }) async {
    expect(requiresAuth, isTrue);
    expect(page, 1);
    path = endpoint.toStringPath();
    filters = queryParameters;
    if (fail) return ApiFailure(ApiException.timeout());
    if (path!.endsWith('v_sales_daily')) salesFilters = filters;
    final data = path!.endsWith('/currencies') ? currencies! : rows;
    return ApiSuccess(
      parser.parse(
        data,
        (item) => fromJson(item as Map<String, dynamic>),
        limit: limit,
        totalFromHeader: exact ? total ?? data.length : null,
      ),
    );
  }
}

void main() {
  const scope = DashboardScope(branch: 4, user: 'u1', warehouses: [2, 3]);
  final today = DateTime(2026, 1, 2, 13);
  late _Api api;
  late DashboardRepository repo;
  setUp(() {
    api = _Api();
    repo = DashboardRepositoryImpl(api);
  });
  test(
    'daily rows aggregate count across channels with correct calendar bounds',
    () async {
      api.rows = [
        {'sale_day': '2025-12-27', 'invoices_count': 4},
        {'sale_day': '2026-01-02', 'invoices_count': 2},
        {'sale_day': '2026-01-02', 'invoices_count': 3},
      ];
      final result = (await repo.read(
        Indicator.sales,
        scope,
        today,
        period: DashboardPeriod.week,
      )).getOrElse(() => fail('expected complete week'));
      expect(api.path, '/rest/v1/v_sales_daily');
      expect(api.filters, {
        'select': 'sale_day,invoices_count',
        'branch_id': 'eq.4',
        'and': '(sale_day.gte.2025-12-27,sale_day.lte.2026-01-02)',
      });
      expect(result.count, 9);
      expect(result.trend.map((e) => e.count), [4, 0, 0, 0, 0, 0, 5]);
    },
  );
  test(
    'a missing header, incomplete week, invalid daily row or failed request never becomes zero',
    () async {
      api.exact = false;
      expect(
        (await repo.read(Indicator.lowStock, scope, today)).isLeft(),
        isTrue,
      );
      api.exact = true;
      api.rows = [
        {'sale_day': '2026-01-02', 'invoices_count': 2},
      ];
      api.total = 2;
      expect((await repo.read(Indicator.sales, scope, today)).isLeft(), isTrue);
      api.total = 1;
      api.rows = [
        {'sale_day': '2026-01-03', 'invoices_count': 4},
      ];
      expect((await repo.read(Indicator.sales, scope, today)).isLeft(), isTrue);
      api.fail = true;
      expect(
        (await repo.read(Indicator.vouchers, scope, today)).isLeft(),
        isTrue,
      );
    },
  );
  test(
    'count reads use the exact total and apply the correct entity scope',
    () async {
      final contracts = {
        Indicator.shift: (
          'v_pos_session_summary',
          {
            'select': 'pos_session_id',
            'branch_id': 'eq.4',
            'cashier_user_id': 'eq.u1',
            'status': 'eq.OPEN',
          },
        ),
        Indicator.inbound: (
          'stock_transfers',
          {
            'select': 'id',
            'status': 'eq.IN_TRANSIT',
            'to_warehouse_id': 'in.(2,3)',
          },
        ),
        Indicator.lowStock: (
          'v_low_stock',
          {
            'select': 'variant_id',
            'branch_id': 'eq.4',
            'warehouse_id': 'in.(2,3)',
          },
        ),
        Indicator.purchases: (
          'purchase_invoices',
          {'select': 'id', 'branch_id': 'eq.4', 'doc_status': 'eq.DRAFT'},
        ),
        Indicator.vouchers: (
          'payments',
          {'select': 'id', 'branch_id': 'eq.4', 'status': 'eq.DRAFT'},
        ),
      };
      for (final entry in contracts.entries) {
        api.total = entry.key == Indicator.shift ? 1 : 13;
        final result = await repo.read(entry.key, scope, today);
        expect(result.getOrElse(() => fail('expected count')).count, api.total);
        expect(api.path, '/rest/v1/${entry.value.$1}');
        expect(api.filters, entry.value.$2);
      }
    },
  );
  test(
    'shift counts are visible only with sales access and the open session must be unique',
    () async {
      const cashier = DashboardScope(
        branch: 4,
        user: 'u1',
        warehouses: [],
        showShiftSales: true,
      );
      api.rows = [
        {'pos_session_id': 41, 'invoices_count': 7},
      ];
      final result = await repo.read(Indicator.shift, cashier, today);
      expect(api.filters!['select'], 'pos_session_id,invoices_count');
      expect(result.getOrElse(() => fail('missing shift')).shiftInvoices, 7);
      api.total = 2;
      expect(
        (await repo.read(Indicator.shift, cashier, today)).isLeft(),
        isTrue,
      );
    },
  );
  test('empty warehouse scope never issues a request', () async {
    const empty = DashboardScope(branch: 4, user: 'x', warehouses: []);
    for (final indicator in [Indicator.lowStock, Indicator.inbound]) {
      expect((await repo.read(indicator, empty, today)).isLeft(), isTrue);
    }
    expect(api.path, isNull);
  });
  test(
    'posted documents use calendar boundaries, branch, type and reversal filters',
    () async {
      for (final id in [Indicator.receipts, Indicator.supplierPayments]) {
        final result = await repo.read(
          id,
          scope,
          today,
          period: DashboardPeriod.previousMonth,
        );
        expect(result.isRight(), isTrue);
        expect(api.path, '/rest/v1/payments');
        expect(api.filters, {
          'select': 'id',
          'branch_id': 'eq.4',
          'status': 'eq.POSTED',
          'payment_type': id == Indicator.receipts
              ? 'eq.CUSTOMER_RECEIPT'
              : 'eq.SUPPLIER_PAYMENT',
          'reversal_of_payment_id': 'is.null',
          'and':
              '(payment_date.gte.${DateTime(2025, 12).toUtc().toIso8601String()},payment_date.lt.${DateTime(2026).toUtc().toIso8601String()})',
        });
      }
      await repo.read(
        Indicator.postedPurchases,
        scope,
        today,
        period: DashboardPeriod.month,
      );
      expect(api.path, '/rest/v1/purchase_invoices');
      expect(api.filters, {
        'select': 'id',
        'branch_id': 'eq.4',
        'doc_status': 'eq.POSTED',
        'and': '(invoice_date.gte.2026-01-01,invoice_date.lte.2026-01-02)',
      });
    },
  );

  const office = DashboardScope(
    branch: 4,
    user: 'mgr',
    warehouses: [],
    showSalesAmounts: true,
  );
  test(
    'today excludes context days and sums precise native currencies independently',
    () async {
      api.rows = [
        {
          'sale_day': '2026-01-01',
          'invoices_count': 40,
          'currency_id': 1,
          'total_amount': '100',
        },
        {
          'sale_day': '2026-01-02',
          'invoices_count': 1,
          'currency_id': 1,
          'total_amount': '9007199254740993.01',
        },
        {
          'sale_day': '2026-01-02',
          'invoices_count': 2,
          'currency_id': 1,
          'total_amount': '0.09',
        },
        {
          'sale_day': '2026-01-02',
          'invoices_count': 3,
          'currency_id': 2,
          'total_amount': '33',
        },
      ];
      api.currencies = [
        {
          'id': 1,
          'code': 'USD',
          'decimal_places': 2,
          'rounding_method': 'HALF_UP',
        },
        {
          'id': 2,
          'code': 'SYP',
          'decimal_places': 0,
          'rounding_method': 'DOWN',
        },
      ];
      final result = (await repo.read(
        Indicator.sales,
        office,
        today,
      )).getOrElse(() => fail('missing totals'));
      expect(api.salesFilters!['select'], contains('total_amount::text'));
      expect(api.filters!['id'], 'in.(1,2)');
      expect(result.count, 6);
      expect(result.trend.last.count, 6);
      expect(result.trend[5].count, 40);
      expect(result.amounts.map((e) => e.currency.label), ['SYP', 'USD']);
      expect(result.amounts.map((e) => e.amount.toPlainString()), [
        '33',
        '9007199254740993.1',
      ]);
      api.currencies!.removeLast();
      expect(
        (await repo.read(Indicator.sales, office, today)).isLeft(),
        isTrue,
      );
      api.rows.last['total_amount'] = 1.0;
      expect(
        (await repo.read(Indicator.sales, office, today)).isLeft(),
        isTrue,
      );
    },
  );

  test(
    'leap month covers the final partial week without dropping days',
    () async {
      api.rows = [
        for (var i = 1; i <= 29; i++)
          {
            'sale_day': '2024-02-${i.toString().padLeft(2, '0')}',
            'invoices_count': i,
          },
      ];
      final result = (await repo.read(
        Indicator.sales,
        scope,
        DateTime(2024, 3, 21),
        period: DashboardPeriod.previousMonth,
      )).getOrElse(() => fail('missing month'));
      expect(
        api.filters!['and'],
        '(sale_day.gte.2024-02-01,sale_day.lte.2024-02-29)',
      );
      expect(result.trend.map((e) => e.count), [28, 77, 126, 175, 29]);
      expect(result.count, 435);
      expect(result.amounts, isEmpty);
    },
  );
}
