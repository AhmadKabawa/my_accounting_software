import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'season.dart';

enum SeasonStatusFilter { all, active, inactive }

enum SeasonSortField {
  name('name'),
  startDate('start_date');

  const SeasonSortField(this.column);
  final String column;

  static SeasonSortField? tryParse(String? key) {
    for (final value in values) {
      if (value.name == key) return value;
    }
    return null;
  }
}

class SeasonSort extends Equatable {
  const SeasonSort(this.field, this.ascending);
  final SeasonSortField field;
  final bool ascending;
  @override
  List<Object?> get props => [field, ascending];
}

class SeasonListQuery extends Equatable implements PagedQuery<SeasonListQuery> {
  const SeasonListQuery({
    this.search = '',
    this.status = SeasonStatusFilter.all,
    this.type,
    this.sortCriteria = const SortCriteria.single(SeasonSortField.startDate),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final SeasonStatusFilter status;
  final SeasonType? type;
  final SortCriteria<SeasonSortField> sortCriteria;
  SeasonSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  List<SeasonSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      SeasonSort(criterion.field, criterion.ascending),
  ];

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != SeasonStatusFilter.all || type != null;
  @override
  SeasonListQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  SeasonListQuery withPage(int value) => copyWith(page: value);
  @override
  SeasonListQuery cleared() => copyWith(
    search: '',
    status: SeasonStatusFilter.all,
    type: null,
    clearType: true,
    page: 1,
  );

  SeasonListQuery withSorts(List<SeasonSort> values) {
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

  SeasonListQuery withSort(SeasonSortField field, bool ascending) => withSorts([
    SeasonSort(field, ascending),
    for (final criterion in sorts)
      if (criterion.field != field) criterion,
  ]);

  bool hasSameSorts(List<SeasonSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((entry) => entry.value == sorts[entry.key]);

  SeasonListQuery copyWith({
    String? search,
    SeasonStatusFilter? status,
    SeasonType? type,
    bool clearType = false,
    SortCriteria<SeasonSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => SeasonListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    type: clearType ? null : type ?? this.type,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [
    search,
    status,
    type,
    sortCriteria,
    page,
    pageSize,
  ];
}
