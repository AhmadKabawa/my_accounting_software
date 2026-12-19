import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum TagStatusFilter { all, active, inactive }

enum TagSortField {
  name('name'),
  slug('slug');

  const TagSortField(this.column);
  final String column;

  static TagSortField? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

class TagSort extends Equatable {
  const TagSort(this.field, this.ascending);
  final TagSortField field;
  final bool ascending;

  @override
  List<Object?> get props => [field, ascending];
}

class TagListQuery extends Equatable implements PagedQuery<TagListQuery> {
  const TagListQuery({
    this.search = '',
    this.status = TagStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(TagSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final TagStatusFilter status;
  final SortCriteria<TagSortField> sortCriteria;
  TagSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  List<TagSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      TagSort(criterion.field, criterion.ascending),
  ];

  bool get isFiltered => hasActiveFilters;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != TagStatusFilter.all;

  @override
  TagListQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  TagListQuery withPage(int value) => copyWith(page: value);

  @override
  TagListQuery cleared() =>
      copyWith(search: '', status: TagStatusFilter.all, page: 1);

  TagListQuery withStatus(TagStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  TagListQuery withSorts(List<TagSort> values) {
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

  TagListQuery withSort(TagSortField field, bool ascending) => withSorts([
    TagSort(field, ascending),
    for (final criterion in sorts)
      if (criterion.field != field) criterion,
  ]);

  bool hasSameSorts(List<TagSort> values) {
    if (values.isEmpty) return false;
    return values.length == sorts.length &&
        values.asMap().entries.every(
          (entry) => entry.value == sorts[entry.key],
        );
  }

  TagListQuery copyWith({
    String? search,
    TagStatusFilter? status,
    SortCriteria<TagSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => TagListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
