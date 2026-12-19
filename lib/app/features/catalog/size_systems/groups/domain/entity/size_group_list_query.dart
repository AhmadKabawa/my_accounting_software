import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_status_filter.dart';

enum SizeGroupSortField {
  name('name'),
  code('code'),
  updated('updated_at');

  const SizeGroupSortField(this.column);
  final String column;

  static SizeGroupSortField? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

class SizeGroupListQuery extends Equatable
    implements PagedQuery<SizeGroupListQuery> {
  const SizeGroupListQuery({
    required this.sizeSystemId,
    this.search = '',
    this.status = SizeStatusFilter.all,
    this.genderId,
    this.sortCriteria = const SortCriteria.single(SizeGroupSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });

  /// The parent system; every request is scoped to it.
  final int sizeSystemId;
  @override
  final String search;
  final SizeStatusFilter status;

  /// Null means "any gender".
  final int? genderId;
  final SortCriteria<SizeGroupSortField> sortCriteria;
  SizeGroupSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != SizeStatusFilter.all || genderId != null;

  @override
  SizeGroupListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  SizeGroupListQuery withPage(int value) => copyWith(page: value);

  @override
  SizeGroupListQuery cleared() => SizeGroupListQuery(
    sizeSystemId: sizeSystemId,
    sortCriteria: sortCriteria,
    pageSize: pageSize,
  );

  SizeGroupListQuery withStatus(SizeStatusFilter value) =>
      status == value ? this : copyWith(status: value, page: 1);

  SizeGroupListQuery withGender(int? value) => genderId == value
      ? this
      : SizeGroupListQuery(
          sizeSystemId: sizeSystemId,
          search: search,
          status: status,
          genderId: value,
          sortCriteria: sortCriteria,
          pageSize: pageSize,
        );

  SizeGroupListQuery withSort(SizeGroupSortField field, bool ascending) =>
      withSortCriteria(
        sortCriteria.promote(
          field,
          ascending ? SortDirection.ascending : SortDirection.descending,
          maxSorts: SizeGroupSortField.values.length,
        ),
      );

  SizeGroupListQuery withSortCriteria(SortCriteria<SizeGroupSortField> value) =>
      value == sortCriteria ? this : copyWith(sortCriteria: value, page: 1);

  SizeGroupListQuery copyWith({
    String? search,
    SizeStatusFilter? status,
    SizeGroupSortField? sortField,
    bool? sortAscending,
    SortCriteria<SizeGroupSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => SizeGroupListQuery(
    sizeSystemId: sizeSystemId,
    search: search ?? this.search,
    status: status ?? this.status,
    genderId: genderId,
    sortCriteria:
        sortCriteria ?? _updatedSortCriteria(sortField, sortAscending),
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  SortCriteria<SizeGroupSortField> _updatedSortCriteria(
    SizeGroupSortField? field,
    bool? ascending,
  ) {
    if (field == null && ascending == null) return sortCriteria;
    return sortCriteria.promote(
      field ?? sortField,
      (ascending ?? sortAscending)
          ? SortDirection.ascending
          : SortDirection.descending,
      maxSorts: SizeGroupSortField.values.length,
    );
  }

  @override
  List<Object?> get props => [
    sizeSystemId,
    search,
    status,
    genderId,
    sortCriteria,
    page,
    pageSize,
  ];
}
