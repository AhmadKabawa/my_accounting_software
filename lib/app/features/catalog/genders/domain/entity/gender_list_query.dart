import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum GenderStatusFilter { all, active, inactive }

enum GenderSortField {
  order('sort_order'),
  name('name'),
  code('code');

  const GenderSortField(this.column);
  final String column;

  static GenderSortField? tryParse(String? value) {
    for (final field in values) {
      if (field.name == value || field.column == value) return field;
    }
    return null;
  }
}

class GenderSort extends Equatable {
  const GenderSort(this.field, this.ascending);
  final GenderSortField field;
  final bool ascending;
  @override
  List<Object?> get props => [field, ascending];
}

class GenderListQuery extends Equatable implements PagedQuery<GenderListQuery> {
  const GenderListQuery({
    this.search = '',
    this.status = GenderStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(GenderSortField.order),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final GenderStatusFilter status;
  final SortCriteria<GenderSortField> sortCriteria;
  GenderSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  List<GenderSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      GenderSort(criterion.field, criterion.ascending),
  ];
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != GenderStatusFilter.all;
  @override
  GenderListQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  GenderListQuery withPage(int value) => copyWith(page: value);
  @override
  GenderListQuery cleared() =>
      copyWith(search: '', status: GenderStatusFilter.all, page: 1);
  GenderListQuery withStatus(GenderStatusFilter value) =>
      value == status ? this : copyWith(status: value, page: 1);
  GenderListQuery withSorts(List<GenderSort> values) {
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

  GenderListQuery withSort(GenderSortField field, bool ascending) => withSorts([
    GenderSort(field, ascending),
    for (final criterion in sorts)
      if (criterion.field != field) criterion,
  ]);

  bool hasSameSorts(List<GenderSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((entry) => entry.value == sorts[entry.key]);
  GenderListQuery copyWith({
    String? search,
    GenderStatusFilter? status,
    SortCriteria<GenderSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => GenderListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
