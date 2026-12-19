import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum BrandStatusFilter { all, active, inactive }

enum BrandSortField {
  name('name'),
  status('is_active'),
  newest('created_at'),
  updated('updated_at');

  const BrandSortField(this.column);
  final String column;

  static BrandSortField? tryParse(String? key) {
    for (final field in values) {
      if (field.name == key) return field;
    }
    return null;
  }
}

class BrandSort extends Equatable {
  const BrandSort(this.field, this.ascending);
  final BrandSortField field;
  final bool ascending;

  @override
  List<Object?> get props => [field, ascending];
}

class BrandListQuery extends Equatable implements PagedQuery<BrandListQuery> {
  const BrandListQuery({
    this.search = '',
    this.status = BrandStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(BrandSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final BrandStatusFilter status;
  final SortCriteria<BrandSortField> sortCriteria;
  BrandSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  List<BrandSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      BrandSort(criterion.field, criterion.ascending),
  ];
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != BrandStatusFilter.all;
  @override
  BrandListQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  BrandListQuery withPage(int value) => copyWith(page: value);
  @override
  BrandListQuery cleared() =>
      copyWith(search: '', status: BrandStatusFilter.all, page: 1);
  BrandListQuery withStatus(BrandStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);
  BrandListQuery withSort({
    required BrandSortField field,
    required bool ascending,
  }) => withSorts([
    BrandSort(field, ascending),
    for (final criterion in sorts)
      if (criterion.field != field) criterion,
  ]);
  BrandListQuery withSorts(List<BrandSort> values) {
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

  bool hasSameSorts(List<BrandSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((entry) => entry.value == sorts[entry.key]);

  BrandListQuery copyWith({
    String? search,
    BrandStatusFilter? status,
    SortCriteria<BrandSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => BrandListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
