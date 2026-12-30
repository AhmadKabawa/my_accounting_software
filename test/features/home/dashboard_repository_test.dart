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
    return ApiSuccess(
      parser.parse(
        rows,
        (item) => fromJson(item as Map<String, dynamic>),
        limit: limit,
        totalFromHeader: exact ? total ?? rows.length : null,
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
      )).getOrElse(() => fail('expected complete week'));
      expect(api.path, '/rest/v1/v_sales_daily');
      expect(api.filters, {
        'select': 'sale_day,invoices_count',
        'branch_id': 'eq.4',
        'and': '(sale_day.gte.2025-12-27,sale_day.lte.2026-01-02)',
      });
      expect(result.count, 9);
      expect(result.week.map((e) => e.count), [4, 0, 0, 0, 0, 0, 5]);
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
}
