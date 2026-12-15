import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';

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
          SalesUnitsSelectionRow(key: saved, colorKey: 'blue', sizeId: 40),
          SalesUnitsSelectionRow(key: draft, colorKey: 'red', sizeId: 42),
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
