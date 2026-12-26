import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_catalog.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_summary.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

CountScope fixtureScope({
  bool write = true,
  bool cost = false,
  bool operate = true,
}) => CountScope(
  AccessSnapshot(
    userId: 'test',
    username: 'test',
    email: null,
    isSuperAdmin: false,
    roles: const [],
    permissions: {
      const Permission('inventory.view'),
      if (write) const Permission('inventory.adjust'),
      if (cost) const Permission('costs.view'),
    },
    branches: [
      AccessBranch(
        id: 1,
        code: 'A',
        name: 'Branch',
        canView: true,
        canOperate: operate,
      ),
    ],
    warehouses: const [
      AccessWarehouse(
        id: 1,
        code: 'W',
        name: 'Warehouse',
        type: 'GENERAL',
        branchId: 1,
        isSellable: true,
      ),
      AccessWarehouse(
        id: 2,
        code: 'X',
        name: 'Outside',
        type: 'GENERAL',
        branchId: 2,
        isSellable: true,
      ),
    ],
    posTerminals: const [],
  ),
);

void main() {
  test(
    'blank differs from explicit zero and repeated scans increase exactly',
    () {
      final line = CountLine(variantId: 1, expected: Decimal.parse('2.5'));
      expect(line.difference, isNull);
      expect(line.matches(CountFilter.uncounted), isTrue);
      line.counted = Decimal.zero;
      expect(line.difference, Decimal.parse('-2.5'));
      line.scan();
      line.scan();
      expect(line.counted, Decimal.parse('2'));
      expect(line.difference, Decimal.parse('-0.5'));
      line.refresh(Decimal.parse('3'));
      expect(line.previousExpected, Decimal.parse('2.5'));
      expect(line.counted, Decimal.parse('2'));
    },
  );
  test(
    'draft snapshot omits uncounted, system and unauthorized cost fields',
    () {
      final draft = CountDraft(
        uuid: CountDraft.newUuid(),
        warehouse: 1,
        date: CountDates.today(),
        initial: [
          CountLine(variantId: 1, expected: Decimal.one, counted: Decimal.zero)
            ..overrideCost = Decimal.one,
          CountLine(variantId: 2, expected: Decimal.one),
        ],
      );
      expect(draft.canPost, isFalse);
      final payload = draft.payload(false);
      final items = payload['p_items'] as List;
      expect(items.length, 1);
      expect(items.single, {
        'variant_id': 1,
        'counted_quantity': '0',
        'notes': null,
      });
      expect(payload['p_header'], isNot(contains('status')));
      expect(draft.payload(true)['p_items'], [
        {
          'variant_id': 1,
          'counted_quantity': '0',
          'notes': null,
          'unit_cost': '1',
        },
      ]);
      expect(draft.payload(false)['p_header'], payload['p_header']);
    },
  );
  test('500 lines keep exact quantity totals separate by sales unit', () {
    final lines = [
      for (var i = 1; i <= 500; i++)
        CountLine(variantId: i, expected: Decimal.zero, counted: Decimal.one),
    ];
    final catalog = CountCatalog(
      {
        for (var i = 1; i <= 500; i++)
          i: CountVariant(
            id: i,
            product: 1,
            sku: 'S$i',
            name: 'Variant',
            active: true,
            unitId: i % 2,
          ),
      },
      const {},
      const {},
      const {},
    );
    final summary = countSummary(lines, catalog);
    expect(summary[0]!.gain, Decimal.fromInt(250));
    expect(summary[1]!.gain, Decimal.fromInt(250));
  });
  test('write requires both permission and warehouse operation', () {
    expect(fixtureScope().operates(1), isTrue);
    expect(fixtureScope().operates(2), isFalse);
    expect(fixtureScope(write: false).operates(1), isFalse);
    expect(fixtureScope(operate: false).operates(1), isFalse);
    expect(fixtureScope().canCosts, isFalse);
  });
  test('Damascus date range uses half-open UTC endpoint', () {
    expect(
      CountDates.start(DateTime(2026, 12, 26)),
      '2026-12-25T21:00:00.000Z',
    );
    expect(CountDates.end(DateTime(2026, 12, 26)), '2026-12-26T21:00:00.000Z');
  });
}
