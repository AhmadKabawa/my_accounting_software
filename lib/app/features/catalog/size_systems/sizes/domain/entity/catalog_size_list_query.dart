import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_status_filter.dart';

enum CatalogSizeSortField {
  /// sort_order, then numeric_value, then id (the group's natural order).
  order('sort_order'),
  name('name'),
  code('code'),
  value('numeric_value');

  const CatalogSizeSortField(this.column);
  final String column;

  static CatalogSizeSortField? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

class CatalogSizeListQuery extends Equatable
    implements PagedQuery<CatalogSizeListQuery> {
  const CatalogSizeListQuery({
    required this.sizeGroupId,
    this.search = '',
    this.status = SizeStatusFilter.all,
    this.sortCriteria = const SortCriteria.single(CatalogSizeSortField.order),
    this.page = 1,
    this.pageSize = 50,
  });

  /// The parent group; every request is scoped to it (D-SZ-2).
  final int sizeGroupId;
  @override
  final String search;
  final SizeStatusFilter status;
  final SortCriteria<CatalogSizeSortField> sortCriteria;
  CatalogSizeSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != SizeStatusFilter.all;

  @override
  CatalogSizeListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  CatalogSizeListQuery withPage(int value) => copyWith(page: value);

  @override
  CatalogSizeListQuery cleared() =>
      copyWith(search: '', status: SizeStatusFilter.all, page: 1);

  CatalogSizeListQuery withStatus(SizeStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  CatalogSizeListQuery withSort(CatalogSizeSortField field, bool ascending) =>
      withSortCriteria(
        sortCriteria.promote(
          field,
          ascending ? SortDirection.ascending : SortDirection.descending,
          maxSorts: CatalogSizeSortField.values.length,
        ),
      );

  CatalogSizeListQuery withSortCriteria(
    SortCriteria<CatalogSizeSortField> value,
  ) => value == sortCriteria ? this : copyWith(sortCriteria: value, page: 1);

  CatalogSizeListQuery copyWith({
    String? search,
    SizeStatusFilter? status,
    CatalogSizeSortField? sortField,
    bool? sortAscending,
    SortCriteria<CatalogSizeSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => CatalogSizeListQuery(
    sizeGroupId: sizeGroupId,
    search: search ?? this.search,
    status: status ?? this.status,
    sortCriteria:
        sortCriteria ?? _updatedSortCriteria(sortField, sortAscending),
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  SortCriteria<CatalogSizeSortField> _updatedSortCriteria(
    CatalogSizeSortField? field,
    bool? ascending,
  ) {
    if (field == null && ascending == null) return sortCriteria;
    return sortCriteria.promote(
      field ?? sortField,
      (ascending ?? sortAscending)
          ? SortDirection.ascending
          : SortDirection.descending,
      maxSorts: CatalogSizeSortField.values.length,
    );
  }

  @override
  List<Object?> get props => [
    sizeGroupId,
    search,
    status,
    sortCriteria,
    page,
    pageSize,
  ];
}
