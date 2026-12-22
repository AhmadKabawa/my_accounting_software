import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

void main() {
  group('SalesUnitsRowKey', () {
    test('round trips saved and draft identities', () {
      const saved = SavedSalesUnitsRowKey(42);
      const draft = DraftSalesUnitsRowKey('local-7');

      expect(SalesUnitsRowKey.tryParse(saved.value), saved);
      expect(SalesUnitsRowKey.tryParse(draft.value), draft);
      expect(saved.value, 'id:42');
      expect(draft.value, 'draft:local-7');
    });

    test('accepts legacy temp keys and serializes them as draft keys', () {
      final parsed = SalesUnitsRowKey.tryParse('temp:local-7');

      expect(parsed, const DraftSalesUnitsRowKey('local-7'));
      expect(parsed!.value, 'draft:local-7');
    });

    test('rejects malformed identities', () {
      expect(SalesUnitsRowKey.tryParse('id:0'), isNull);
      expect(SalesUnitsRowKey.tryParse('id:abc'), isNull);
      expect(SalesUnitsRowKey.tryParse('draft:'), isNull);
      expect(SalesUnitsRowKey.tryParse('unknown:1'), isNull);
    });
  });

  test(
    'restores saved tab search and filters while retaining shared selection',
    () {
      final view = SalesUnitsViewController();
      addTearDown(view.dispose);
      view.setSearch('navy');
      view.setColorFilter('temp:blue');
      view.setSizeFilter(42);
      view.setStatusFilter(SalesUnitsStatusFilter.active);
      view.setSelectedRowKeys({'id:7', 'draft:local-2'});

      view.setTab(SalesUnitsTab.price, canViewCosts: true);
      view.setTab(SalesUnitsTab.barcode, canViewCosts: true);

      expect(view.state.query.search, isEmpty);
      expect(view.inactiveFilterTabs, [SalesUnitsTab.variants]);
      view.setTab(SalesUnitsTab.variants, canViewCosts: true);
      expect(view.state.query.search, 'navy');
      expect(view.state.query.colorKey, 'temp:blue');
      expect(view.state.query.sizeId, 42);
      expect(view.state.query.status, SalesUnitsStatusFilter.active);
      expect(view.state.selectedRowKeys, {'id:7', 'draft:local-2'});
    },
  );

  test(
    'table controller adapts saved and draft selection to shared view state',
    () {
      final view = SalesUnitsViewController();
      final table = SalesUnitsTableController(viewController: view);
      table.updateSelection({'id:7', 'draft:local-2'});
      expect(view.state.selectedRowKeys, {'id:7', 'draft:local-2'});
      expect(table.isSelected('draft:local-2'), isTrue);
      table.dispose();
      view.dispose();
    },
  );

  test('keeps independent filtered keys for concurrently mounted tabs', () {
    final view = SalesUnitsViewController();
    final table = SalesUnitsTableController(viewController: view);
    addTearDown(view.dispose);
    addTearDown(table.dispose);

    table.setVisibleRowKeys(SalesUnitsTab.variants, {'id:1', 'draft:local-2'});
    table.setVisibleRowKeys(SalesUnitsTab.price, {'id:3'});
    table.setVisibleRowKeys(SalesUnitsTab.barcode, {'id:4', 'id:5'});
    table.setVisibleRowKeys(SalesUnitsTab.quantity, {'id:1'});
    view.setTab(SalesUnitsTab.barcode, canViewCosts: true);

    expect(table.visibleRowKeysFor(SalesUnitsTab.variants), {
      'id:1',
      'draft:local-2',
    });
    expect(table.visibleRowKeysFor(SalesUnitsTab.price), {'id:3'});
    expect(table.visibleRowKeysFor(SalesUnitsTab.barcode), {'id:4', 'id:5'});
    expect(table.visibleRowKeysFor(SalesUnitsTab.quantity), {'id:1'});
  });

  group('SalesUnitsSelectionScope', () {
    const saved = SavedSalesUnitsRowKey(1);
    const draft = DraftSalesUnitsRowKey('d1');

    test('identifies homogeneous color and size selection', () {
      final scope = SalesUnitsSelectionScope.fromRows(
        selected: const [
          SalesUnitsSelectionRow(key: saved, colorKey: 'blue', sizeId: 40),
          SalesUnitsSelectionRow(key: draft, colorKey: 'blue', sizeId: 40),
        ],
        totalCount: 5,
      );

      expect(scope.kind, SalesUnitsSelectionKind.sameColorAndSize);
      expect(scope.hasHomogeneousColor, isTrue);
      expect(scope.hasHomogeneousSize, isTrue);
    });

    test('identifies all rows and exposes homogeneous fields', () {
      final scope = SalesUnitsSelectionScope.fromRows(
        selected: const [
          SalesUnitsSelectionRow(
            key: saved,
            colorKey: 'blue',
            sizeId: 40,
            unitId: 1,
          ),
          SalesUnitsSelectionRow(
            key: draft,
            colorKey: 'red',
            sizeId: 42,
            unitId: 2,
          ),
        ],
        totalCount: 2,
      );

      expect(scope.kind, SalesUnitsSelectionKind.all);
      expect(scope.homogeneousFields, isEmpty);
      expect(scope.coversAllRows, isTrue);
    });

    test('identifies mixed selection', () {
      final scope = SalesUnitsSelectionScope.fromRows(
        selected: const [
          SalesUnitsSelectionRow(key: saved, colorKey: 'blue', sizeId: 40),
          SalesUnitsSelectionRow(key: draft, colorKey: 'red', sizeId: 42),
        ],
        totalCount: 4,
      );

      expect(scope.kind, SalesUnitsSelectionKind.mixed);
    });
  });
}
