import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season_list_query.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/season_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';

void main() {
  group('SeasonListQuery', () {
    test('defaults to the approved start date ordering and no filters', () {
      const query = SeasonListQuery();
      expect(query.sortField, SeasonSortField.startDate);
      expect(query.sortAscending, isTrue);
      expect(query.hasActiveFilters, isFalse);
    });
    test('stores the enum rather than API string values', () {
      const query = SeasonListQuery(type: SeasonType.winter);
      expect(query.type, SeasonType.winter);
      expect(SeasonType.winter.labelKey, SeasonsKeys.winter);
      expect(query.hasActiveFilters, isTrue);
    });
    test('sorts by name and start date using typed sort fields', () {
      const query = SeasonListQuery();
      final sorted = query.withSorts(const [
        SeasonSort(SeasonSortField.name, false),
        SeasonSort(SeasonSortField.startDate, true),
      ]);
      expect(sorted.sorts, const [
        SeasonSort(SeasonSortField.name, false),
        SeasonSort(SeasonSortField.startDate, true),
      ]);
      expect(SeasonSortField.tryParse('startDate'), SeasonSortField.startDate);
      expect(SeasonSortField.tryParse('unknown'), isNull);
    });
    test('search resets page and marks filters active', () {
      const query = SeasonListQuery(page: 3);
      final next = query.withSearch('summer');
      expect(next.search, 'summer');
      expect(next.page, 1);
      expect(next.hasActiveFilters, isTrue);
    });
    test('cleared resets filters and preserves approved ordering', () {
      final query = const SeasonListQuery(
        search: 'winter',
        status: SeasonStatusFilter.inactive,
        type: SeasonType.winter,
        page: 4,
      ).withSort(SeasonSortField.startDate, false);
      final cleared = query.cleared();
      expect(cleared.search, isEmpty);
      expect(cleared.status, SeasonStatusFilter.all);
      expect(cleared.type, isNull);
      expect(cleared.sortField, SeasonSortField.startDate);
      expect(cleared.sortAscending, isFalse);
      expect(cleared.page, 1);
    });
  });
}
