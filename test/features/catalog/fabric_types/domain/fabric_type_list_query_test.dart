import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type_list_query.dart';

void main() {
  group('FabricTypeListQuery', () {
    test('stores a typed category and clears it', () {
      const query = FabricTypeListQuery(category: FabricCategory.knit);
      expect(query.category, FabricCategory.knit);
      final cleared = query.cleared();
      expect(cleared.category, isNull);
      expect(cleared.hasActiveFilters, isFalse);
    });
    test('search resets page and activates filters', () {
      const query = FabricTypeListQuery(page: 4);
      final next = query.withSearch('rib');
      expect(next.search, 'rib');
      expect(next.page, 1);
      expect(next.hasActiveFilters, isTrue);
    });
    test('preserves ordered multi-sort criteria', () {
      const query = FabricTypeListQuery();
      final sorted = query.withSorts(const [
        FabricTypeSort(FabricTypeSortField.code, false),
        FabricTypeSort(FabricTypeSortField.name, true),
      ]);
      expect(sorted.sorts, const [
        FabricTypeSort(FabricTypeSortField.code, false),
        FabricTypeSort(FabricTypeSortField.name, true),
      ]);
      expect(FabricTypeSortField.tryParse('code'), FabricTypeSortField.code);
      expect(FabricTypeSortField.tryParse('unknown'), isNull);
    });
  });
}
