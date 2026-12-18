import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum CurrencyStatusFilter { all, active, inactive }

enum CurrencySortField {
  code('code'),
  name('name'),
  createdAt('created_at');

  const CurrencySortField(this.column);
  final String column;
}

class CurrencyListQuery extends Equatable
    implements PagedQuery<CurrencyListQuery> {
  const CurrencyListQuery({
    this.search = '',
    this.status = CurrencyStatusFilter.all,
    this.countryId,
    this.sortCriteria = const SortCriteria.single(
      CurrencySortField.code,
      direction: SortDirection.ascending,
    ),
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final CurrencyStatusFilter status;
  final int? countryId;
  final SortCriteria<CurrencySortField> sortCriteria;
  @override
  final int page, pageSize;
  CurrencySortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != CurrencyStatusFilter.all ||
      countryId != null;
  @override
  CurrencyListQuery withSearch(String v) => copyWith(search: v, page: 1);
  @override
  CurrencyListQuery withPage(int v) => copyWith(page: v);
  @override
  CurrencyListQuery cleared() => copyWith(
    search: '',
    status: CurrencyStatusFilter.all,
    clearCountry: true,
    page: 1,
  );
  CurrencyListQuery copyWith({
    String? search,
    CurrencyStatusFilter? status,
    int? countryId,
    bool clearCountry = false,
    SortCriteria<CurrencySortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => CurrencyListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    countryId: clearCountry ? null : countryId ?? this.countryId,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  CurrencyListQuery withSort(CurrencySortField f, bool a) => copyWith(
    sortCriteria: SortCriteria.single(
      f,
      direction: a ? SortDirection.ascending : SortDirection.descending,
    ),
    page: 1,
  );
  @override
  List<Object?> get props => [
    search,
    status,
    countryId,
    sortCriteria,
    page,
    pageSize,
  ];
}
