import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/reports/data/report_mapping.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';

void main() {
  final query = ReportQuery.initial(DateTime.utc(2026, 12, 28), 1);
  Map<String, dynamic> row(int currency, String code, String? net) => {
    'day': '2026-12-28',
    'branch_id': 1,
    'branch_name': 'A',
    'cashier_id': 'cashier',
    'cashier_name': 'Cashier',
    'currency_id': currency,
    'currency_code': code,
    'gross': '100.0001',
    'refunds': '29.9999',
    'net': net,
    'incomplete': net == null ? 1 : 0,
  };

  test(
    'request keeps business calendar date, native case and exact filters',
    () {
      final request = ReportMapping.request(
        query.copyWith(
          type: ReportType.profit,
          cashier: 'alice',
          page: 2,
          pageSize: 50,
          sort: ReportSort.currency,
          ascending: false,
        ),
      );
      expect(request.keys.toSet(), {
        'p_report',
        'p_from',
        'p_through',
        'p_branch_id',
        'p_warehouse_id',
        'p_cashier',
        'p_search',
        'p_page',
        'p_page_size',
        'p_sort',
        'p_ascending',
      });
      expect(request['p_report'], 'profit');
      expect(request['p_from'], '2026-11-29');
      expect(request['p_through'], '2026-12-28');
      expect(request['p_branch_id'], 1);
      expect(request['p_cashier'], 'alice');
      expect(request['p_page'], 2);
      expect(request['p_page_size'], 50);
      final valuation = ReportMapping.request(
        query.forType(ReportType.valuation).copyWith(warehouseId: 7),
      );
      expect(valuation['p_from'], isNull);
      expect(valuation['p_through'], isNull);
      expect(valuation['p_warehouse_id'], 7);
    },
  );

  test('parses exact native decimals, unknown values and server total', () {
    final result = ReportMapping.page({
      'total_count': 52,
      'incomplete_count': 3,
      'rows': [row(1, 'USD', '70.0002'), row(2, 'EUR', null)],
    }, query.copyWith(page: 2));
    expect(result.items.first.net!.toPlainString(), '70.0002');
    expect(result.items.first.net!.currencyId, 1);
    expect(result.items.last.net, isNull);
    expect(result.items.last.currencyId, 2);
    expect(result.totalPages, 3);
    expect(result.currentPage, 2);
    expect(result.incompleteCount, 3);
    expect(
      () => ReportMapping.row({...row(1, 'USD', '1'), 'net': 1.2}),
      throwsFormatException,
    );
  });

  test('rejects invalid page contract and preserves empty result', () {
    expect(
      ReportMapping.page({
        'total_count': 0,
        'incomplete_count': 0,
        'rows': [],
      }, query).items,
      isEmpty,
    );
    expect(
      () => ReportMapping.page({
        'total_count': 1,
        'incomplete_count': 2,
        'rows': [],
      }, query),
      throwsFormatException,
    );
  });

  test('report permissions and branch/warehouse scope fail closed', () {
    ReportScope scope(Set<Permission> permissions) => ReportScope(
      AccessSnapshot(
        userId: 'u',
        username: 'test',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: permissions,
        branches: const [
          AccessBranch(
            id: 1,
            code: 'A',
            name: 'Branch A',
            canView: true,
            canOperate: false,
          ),
          AccessBranch(
            id: 2,
            code: 'B',
            name: 'Branch B',
            canView: false,
            canOperate: false,
          ),
        ],
        warehouses: const [
          AccessWarehouse(
            id: 7,
            code: 'W',
            name: 'Warehouse',
            type: 'SELLABLE',
            branchId: 1,
            isSellable: true,
          ),
        ],
        posTerminals: [],
      ),
    );
    final read = scope({ReportScope.read});
    expect(read.types, [ReportType.sales]);
    expect(read.allows(query), isTrue);
    expect(read.allows(query.copyWith(branchId: 2)), isFalse);
    expect(read.allows(query.forType(ReportType.profit)), isFalse);
    expect(read.allows(query.forType(ReportType.valuation)), isFalse);
    final both = scope({ReportScope.read, ReportScope.costs});
    expect(both.allows(query.forType(ReportType.profit)), isTrue);
    expect(
      both.allows(query.forType(ReportType.valuation).copyWith(warehouseId: 7)),
      isTrue,
    );
    expect(
      both.allows(query.forType(ReportType.valuation).copyWith(warehouseId: 8)),
      isFalse,
    );
    expect(scope({ReportScope.costs}).types, isEmpty);
  });
}
