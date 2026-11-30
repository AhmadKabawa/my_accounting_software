import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/features/catalog/units/domain/entity/catalog_unit.dart';

enum UnitStatusFilter { all, active, inactive }

enum UnitSortField { name }

class UnitListQuery extends Equatable implements PagedQuery<UnitListQuery> {
  const UnitListQuery({
    this.search = '',
    this.status = UnitStatusFilter.all,
    this.type,
    this.page = 1,
    this.pageSize = 25,
    this.sortCriteria = const SortCriteria.single(UnitSortField.name),
  });
  @override
  final String search;
  final UnitStatusFilter status;
  final UnitType? type;
  @override
  final int page;
  @override
  final int pageSize;
  final SortCriteria<UnitSortField> sortCriteria;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != UnitStatusFilter.all || type != null;
  @override
  UnitListQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  UnitListQuery withPage(int value) => copyWith(page: value);
  @override
  UnitListQuery cleared() =>
      UnitListQuery(pageSize: pageSize, sortCriteria: sortCriteria);
  UnitListQuery copyWith({
    String? search,
    UnitStatusFilter? status,
    UnitType? type,
    bool clearType = false,
    int? page,
    int? pageSize,
    bool? sortAscending,
    SortCriteria<UnitSortField>? sortCriteria,
  }) => UnitListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    type: clearType ? null : type ?? this.type,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sortCriteria:
        sortCriteria ??
        (sortAscending == null
            ? this.sortCriteria
            : this.sortCriteria.withDirection(
                0,
                sortAscending
                    ? SortDirection.ascending
                    : SortDirection.descending,
              )),
  );
  UnitListQuery withSort(bool ascending) =>
      copyWith(sortAscending: ascending, page: 1);
  @override
  List<Object?> get props => [
    search,
    status,
    type,
    page,
    pageSize,
    sortCriteria,
  ];
}
