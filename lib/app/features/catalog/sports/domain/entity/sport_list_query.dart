import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum SportStatusFilter { all, active, inactive }

enum SportSortField {
  order('sort_order'),
  name('name'),
  code('code');

  const SportSortField(this.column);
  final String column;

  static SportSortField? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name || value.column == name) return value;
    }
    return null;
  }
}

class SportSort extends Equatable {
  const SportSort(this.field, this.ascending);
  final SportSortField field;
  final bool ascending;

  @override
  List<Object?> get props => [field, ascending];
}

class SportListQuery extends Equatable implements PagedQuery<SportListQuery> {
  const SportListQuery({
    this.search = '',
    this.status = SportStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(SportSortField.order),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final SportStatusFilter status;
  final SortCriteria<SportSortField> sortCriteria;
  SportSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  List<SportSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      SportSort(criterion.field, criterion.ascending),
  ];

  bool get isFiltered => hasActiveFilters;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != SportStatusFilter.all;

  @override
  SportListQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  SportListQuery withPage(int value) => copyWith(page: value);

  @override
  SportListQuery cleared() =>
      copyWith(search: '', status: SportStatusFilter.all, page: 1);

  SportListQuery withStatus(SportStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  SportListQuery withSorts(List<SportSort> values) {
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

  SportListQuery withSort(SportSortField field, bool ascending) => withSorts([
    SportSort(field, ascending),
    for (final criterion in sorts)
      if (criterion.field != field) criterion,
  ]);

  bool hasSameSorts(List<SportSort> values) {
    if (values.isEmpty) return false;
    return values.length == sorts.length &&
        values.asMap().entries.every(
          (entry) => entry.value == sorts[entry.key],
        );
  }

  SportListQuery copyWith({
    String? search,
    SportStatusFilter? status,
    SortCriteria<SportSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => SportListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
