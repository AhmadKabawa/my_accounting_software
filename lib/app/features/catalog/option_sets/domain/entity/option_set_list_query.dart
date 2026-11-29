import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum OptionSetStatusFilter { all, active, inactive }

enum OptionSetSortField {
  name('name'),
  optionCount('options.count');

  const OptionSetSortField(this.column);
  final String column;
  static OptionSetSortField? tryParse(String? value) {
    for (final field in values) {
      if (field.name == value) return field;
    }
    return null;
  }
}

class OptionSetListQuery extends Equatable
    implements PagedQuery<OptionSetListQuery> {
  const OptionSetListQuery({
    this.search = '',
    this.status = OptionSetStatusFilter.all,
    this.page = 1,
    this.pageSize = 25,
    this.sortCriteria = const SortCriteria.single(OptionSetSortField.name),
  });
  @override
  final String search;
  final OptionSetStatusFilter status;
  @override
  final int page;
  @override
  final int pageSize;
  final SortCriteria<OptionSetSortField> sortCriteria;
  OptionSetSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != OptionSetStatusFilter.all;
  @override
  OptionSetListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  OptionSetListQuery withPage(int value) => copyWith(page: value);
  @override
  OptionSetListQuery cleared() =>
      OptionSetListQuery(pageSize: pageSize, sortCriteria: sortCriteria);
  OptionSetListQuery copyWith({
    String? search,
    OptionSetStatusFilter? status,
    int? page,
    int? pageSize,
    OptionSetSortField? sortField,
    bool? sortAscending,
    SortCriteria<OptionSetSortField>? sortCriteria,
  }) => OptionSetListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sortCriteria:
        sortCriteria ?? _updatedSortCriteria(sortField, sortAscending),
  );
  OptionSetListQuery withSort(OptionSetSortField field, bool ascending) =>
      withSortCriteria(
        sortCriteria.promote(
          field,
          ascending ? SortDirection.ascending : SortDirection.descending,
          maxSorts: OptionSetSortField.values.length,
        ),
      );

  OptionSetListQuery withSortCriteria(SortCriteria<OptionSetSortField> value) =>
      value == sortCriteria ? this : copyWith(sortCriteria: value, page: 1);

  SortCriteria<OptionSetSortField> _updatedSortCriteria(
    OptionSetSortField? field,
    bool? ascending,
  ) {
    if (field == null && ascending == null) return sortCriteria;
    return sortCriteria.promote(
      field ?? sortField,
      (ascending ?? sortAscending)
          ? SortDirection.ascending
          : SortDirection.descending,
      maxSorts: OptionSetSortField.values.length,
    );
  }

  @override
  List<Object?> get props => [search, status, page, pageSize, sortCriteria];
}
