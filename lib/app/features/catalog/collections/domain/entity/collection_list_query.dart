import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum CollectionScheduleFilter { all, upcoming, ongoing, ended }

enum CollectionSortField {
  name('name'),
  startDate('start_date'),
  endDate('end_date');

  const CollectionSortField(this.column);
  final String column;
  static CollectionSortField? tryParse(String? key) {
    for (final value in values) {
      if (value.name == key) return value;
    }
    return null;
  }
}

class CollectionSort extends Equatable {
  const CollectionSort(this.field, this.ascending);
  final CollectionSortField field;
  final bool ascending;
  @override
  List<Object?> get props => [field, ascending];
}

class CollectionListQuery extends Equatable
    implements PagedQuery<CollectionListQuery> {
  const CollectionListQuery({
    this.search = '',
    this.schedule = CollectionScheduleFilter.all,
    this.sortCriteria = const SortCriteria.single(CollectionSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final CollectionScheduleFilter schedule;
  final SortCriteria<CollectionSortField> sortCriteria;
  CollectionSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;
  List<CollectionSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      CollectionSort(criterion.field, criterion.ascending),
  ];
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || schedule != CollectionScheduleFilter.all;
  @override
  CollectionListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  CollectionListQuery withPage(int value) => copyWith(page: value);
  @override
  CollectionListQuery cleared() =>
      copyWith(search: '', schedule: CollectionScheduleFilter.all, page: 1);
  CollectionListQuery withSorts(List<CollectionSort> values) {
    if (values.isEmpty || hasSameSorts(values)) return this;
    return copyWith(
      sortCriteria: SortCriteria.of([
        for (final value in values)
          SortCriterion(
            value.field,
            value.ascending
                ? SortDirection.ascending
                : SortDirection.descending,
          ),
      ]),
      page: 1,
    );
  }

  CollectionListQuery withSort(CollectionSortField field, bool ascending) =>
      withSorts([
        CollectionSort(field, ascending),
        for (final criterion in sorts)
          if (criterion.field != field) criterion,
      ]);

  bool hasSameSorts(List<CollectionSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((e) => e.value == sorts[e.key]);
  CollectionListQuery copyWith({
    String? search,
    CollectionScheduleFilter? schedule,
    SortCriteria<CollectionSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => CollectionListQuery(
    search: search ?? this.search,
    schedule: schedule ?? this.schedule,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  @override
  List<Object?> get props => [search, schedule, sortCriteria, page, pageSize];
}
