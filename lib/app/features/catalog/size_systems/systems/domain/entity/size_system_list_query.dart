import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_status_filter.dart';

enum SizeSystemSortField {
  name('name'),
  code('code'),
  updated('updated_at');

  const SizeSystemSortField(this.column);
  final String column;

  static SizeSystemSortField? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

class SizeSystemListQuery extends Equatable
    implements PagedQuery<SizeSystemListQuery> {
  const SizeSystemListQuery({
    this.search = '',
    this.status = SizeStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(SizeSystemSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final SizeStatusFilter status;
  final SortCriteria<SizeSystemSortField> sortCriteria;
  SizeSystemSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != SizeStatusFilter.all;

  @override
  SizeSystemListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  SizeSystemListQuery withPage(int value) => copyWith(page: value);

  @override
  SizeSystemListQuery cleared() => copyWith(
    search: '',
    status: SizeStatusFilter.all,
    sortCriteria: sortCriteria,
    page: 1,
  );

  SizeSystemListQuery withStatus(SizeStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  SizeSystemListQuery withSort(SizeSystemSortField field, bool ascending) =>
      withSortCriteria(
        sortCriteria.promote(
          field,
          ascending ? SortDirection.ascending : SortDirection.descending,
          maxSorts: SizeSystemSortField.values.length,
        ),
      );

  SizeSystemListQuery withSortCriteria(
    SortCriteria<SizeSystemSortField> value,
  ) => value == sortCriteria ? this : copyWith(sortCriteria: value, page: 1);

  SizeSystemListQuery copyWith({
    String? search,
    SizeStatusFilter? status,
    SizeSystemSortField? sortField,
    bool? sortAscending,
    SortCriteria<SizeSystemSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => SizeSystemListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria:
        sortCriteria ?? _updatedSortCriteria(sortField, sortAscending),
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  SortCriteria<SizeSystemSortField> _updatedSortCriteria(
    SizeSystemSortField? field,
    bool? ascending,
  ) {
    if (field == null && ascending == null) return sortCriteria;
    return sortCriteria.promote(
      field ?? sortField,
      (ascending ?? sortAscending)
          ? SortDirection.ascending
          : SortDirection.descending,
      maxSorts: SizeSystemSortField.values.length,
    );
  }

  @override
  List<Object?> get props => [search, status, sortCriteria, page, pageSize];
}
