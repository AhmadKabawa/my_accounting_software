import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection_list_query.dart';

void main() {
  group('CollectionListQuery', () {
    test('defaults to name ordering and no filters', () {
      const query = CollectionListQuery();
      expect(query.sortField, CollectionSortField.name);
      expect(query.hasActiveFilters, isFalse);
    });
    test('schedule filter and sort options are typed', () {
      const query = CollectionListQuery(
        schedule: CollectionScheduleFilter.ended,
      );
      expect(query.schedule, CollectionScheduleFilter.ended);
      final sorted = query.withSorts(const [
        CollectionSort(CollectionSortField.startDate, true),
        CollectionSort(CollectionSortField.endDate, false),
      ]);
      expect(sorted.sorts, const [
        CollectionSort(CollectionSortField.startDate, true),
        CollectionSort(CollectionSortField.endDate, false),
      ]);
      expect(
        CollectionSortField.tryParse('endDate'),
        CollectionSortField.endDate,
      );
      expect(CollectionSortField.tryParse('invalid'), isNull);
    });
    test('search resets page', () {
      const query = CollectionListQuery(page: 3);
      final next = query.withSearch('capsule');
      expect(next.search, 'capsule');
      expect(next.page, 1);
      expect(next.hasActiveFilters, isTrue);
    });
    test('cleared removes schedule filter and preserves sort direction', () {
      final query = const CollectionListQuery(
        search: 'capsule',
        schedule: CollectionScheduleFilter.ended,
        page: 4,
      ).withSort(CollectionSortField.name, false);
      final cleared = query.cleared();
      expect(cleared.search, isEmpty);
      expect(cleared.schedule, CollectionScheduleFilter.all);
      expect(cleared.sortField, CollectionSortField.name);
      expect(cleared.sortAscending, isFalse);
      expect(cleared.page, 1);
    });
  });
}
