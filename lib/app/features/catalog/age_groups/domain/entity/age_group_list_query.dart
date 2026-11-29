import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum AgeGroupStatusFilter { all, active, inactive }

enum AgeGroupSortField {
  order('sort_order'),
  name('name');

  const AgeGroupSortField(this.column);
  final String column;
  static AgeGroupSortField? tryParse(String? value) {
    for (final field in values) {
      if (field.name == value) return field;
    }
    return null;
  }
}

class AgeGroupListQuery extends Equatable
    implements PagedQuery<AgeGroupListQuery> {
  const AgeGroupListQuery({
    this.search = '',
    this.status = AgeGroupStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(AgeGroupSortField.order),
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final AgeGroupStatusFilter status;
  final SortCriteria<AgeGroupSortField> sortCriteria;
  AgeGroupSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != AgeGroupStatusFilter.all;
  @override
  AgeGroupListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  AgeGroupListQuery withPage(int value) => copyWith(page: value);
  @override
  AgeGroupListQuery cleared() => copyWith(
    search: '',
    status: AgeGroupStatusFilter.all,
    sortCriteria: sortCriteria,
    page: 1,
  );
  AgeGroupListQuery withStatus(AgeGroupStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);
  AgeGroupListQuery withSort(AgeGroupSortField field, bool ascending) =>
      withSortCriteria(
        sortCriteria.promote(
          field,
          ascending ? SortDirection.ascending : SortDirection.descending,
          maxSorts: AgeGroupSortField.values.length,
        ),
      );

  AgeGroupListQuery withSortCriteria(SortCriteria<AgeGroupSortField> value) =>
      value == sortCriteria ? this : copyWith(sortCriteria: value, page: 1);
  AgeGroupListQuery copyWith({
    String? search,
    AgeGroupStatusFilter? status,
    AgeGroupSortField? sortField,
    bool? sortAscending,
    SortCriteria<AgeGroupSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => AgeGroupListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria:
        sortCriteria ?? _updatedSortCriteria(sortField, sortAscending),
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  SortCriteria<AgeGroupSortField> _updatedSortCriteria(
    AgeGroupSortField? field,
    bool? ascending,
  ) {
    if (field == null && ascending == null) return sortCriteria;
    return sortCriteria.promote(
      field ?? sortField,
      (ascending ?? sortAscending)
          ? SortDirection.ascending
          : SortDirection.descending,
      maxSorts: AgeGroupSortField.values.length,
    );
  }

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
