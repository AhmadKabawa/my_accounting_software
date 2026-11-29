import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection_list_query.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/collection_schedule_presentation.dart';

void main() {
  CatalogCollection collection({DateTime? start, DateTime? end}) =>
      CatalogCollection(
        id: 1,
        name: 'Season',
        code: 'SEASON',
        isActive: true,
        startDate: start,
        endDate: end,
      );
  test(
    'classifies upcoming, ongoing and ended using Syria wall-clock date',
    () {
      final now = DateTime.utc(2026, 4, 30, 22);
      expect(
        collection(
          start: DateTime(2026, 5, 2),
          end: DateTime(2026, 8, 1),
        ).scheduleAt(now),
        CollectionScheduleFilter.upcoming,
      );
      expect(
        collection(
          start: DateTime(2026, 5, 1),
          end: DateTime(2026, 8, 1),
        ).scheduleAt(now),
        CollectionScheduleFilter.ongoing,
      );
      expect(
        collection(
          start: DateTime(2026, 1, 1),
          end: DateTime(2026, 4, 30),
        ).scheduleAt(now),
        CollectionScheduleFilter.ended,
      );
    },
  );
  test(
    'missing date boundaries remain ongoing unless the other bound decides',
    () {
      final now = DateTime(2026, 5, 1, 12);
      expect(collection().scheduleAt(now), CollectionScheduleFilter.ongoing);
      expect(
        collection(start: DateTime(2026, 6, 1)).scheduleAt(now),
        CollectionScheduleFilter.upcoming,
      );
      expect(
        collection(end: DateTime(2026, 4, 1)).scheduleAt(now),
        CollectionScheduleFilter.ended,
      );
    },
  );
}
