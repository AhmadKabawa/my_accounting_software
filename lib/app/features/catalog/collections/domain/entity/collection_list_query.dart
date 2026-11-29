import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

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
    this.sortField = CollectionSortField.name,
    this.sortAscending = true,
    this.thenSorts = const [],
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final CollectionScheduleFilter schedule;
  final CollectionSortField sortField;
  final bool sortAscending;
  final List<CollectionSort> thenSorts;
  @override
  final int page;
  @override
  final int pageSize;
  List<CollectionSort> get sorts => [
    CollectionSort(sortField, sortAscending),
    ...thenSorts,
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
      sortField: values.first.field,
      sortAscending: values.first.ascending,
      thenSorts: values.skip(1).toList(),
      page: 1,
    );
  }

  bool hasSameSorts(List<CollectionSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((e) => e.value == sorts[e.key]);
  CollectionListQuery copyWith({
    String? search,
    CollectionScheduleFilter? schedule,
    CollectionSortField? sortField,
    bool? sortAscending,
    List<CollectionSort>? thenSorts,
    int? page,
    int? pageSize,
  }) => CollectionListQuery(
    search: search ?? this.search,
    schedule: schedule ?? this.schedule,
    sortField: sortField ?? this.sortField,
    sortAscending: sortAscending ?? this.sortAscending,
    thenSorts: thenSorts ?? this.thenSorts,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  @override
  List<Object?> get props => [
    search,
    schedule,
    sortField,
    sortAscending,
    thenSorts,
    page,
    pageSize,
  ];
}
