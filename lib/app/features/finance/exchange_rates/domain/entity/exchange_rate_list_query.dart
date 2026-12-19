import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum ExchangeRateSource {
  manual('manual'),
  system('system'),
  bank('bank'),
  market('market');

  const ExchangeRateSource(this.code);
  final String code;
  static ExchangeRateSource fromCode(String s) =>
      values.firstWhere((e) => e.code == s, orElse: () => manual);
}

enum ExchangeRateSourceFilter { all, manual, system, bank, market }

enum ExchangeRateApprovalFilter { all, approved, pending }

enum ExchangeRateSortField {
  rateDate('rate_date'),
  rate('rate');

  const ExchangeRateSortField(this.column);
  final String column;
}

class ExchangeRateListQuery extends Equatable
    implements PagedQuery<ExchangeRateListQuery> {
  const ExchangeRateListQuery({
    this.search = '',
    this.fromCurrencyId,
    this.toCurrencyId,
    this.source = ExchangeRateSourceFilter.all,
    this.approval = ExchangeRateApprovalFilter.all,
    this.dateFrom,
    this.dateTo,
    this.sortCriteria = const SortCriteria.single(
      ExchangeRateSortField.rateDate,
      direction: SortDirection.descending,
    ),
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final int? fromCurrencyId, toCurrencyId;
  final ExchangeRateSourceFilter source;
  final ExchangeRateApprovalFilter approval;
  final DateTime? dateFrom, dateTo;
  final SortCriteria<ExchangeRateSortField> sortCriteria;
  @override
  final int page, pageSize;
  ExchangeRateSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      fromCurrencyId != null ||
      toCurrencyId != null ||
      source != ExchangeRateSourceFilter.all ||
      approval != ExchangeRateApprovalFilter.all ||
      dateFrom != null ||
      dateTo != null;
  @override
  ExchangeRateListQuery withSearch(String v) => copyWith(search: v, page: 1);
  @override
  ExchangeRateListQuery withPage(int v) => copyWith(page: v);
  @override
  ExchangeRateListQuery cleared() => copyWith(
    search: '',
    clearFrom: true,
    clearTo: true,
    source: ExchangeRateSourceFilter.all,
    approval: ExchangeRateApprovalFilter.all,
    clearDateFrom: true,
    clearDateTo: true,
    page: 1,
  );
  ExchangeRateListQuery copyWith({
    String? search,
    int? fromCurrencyId,
    int? toCurrencyId,
    bool clearFrom = false,
    bool clearTo = false,
    ExchangeRateSourceFilter? source,
    ExchangeRateApprovalFilter? approval,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool clearDateFrom = false,
    bool clearDateTo = false,
    SortCriteria<ExchangeRateSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => ExchangeRateListQuery(
    search: search ?? this.search,
    fromCurrencyId: clearFrom ? null : fromCurrencyId ?? this.fromCurrencyId,
    toCurrencyId: clearTo ? null : toCurrencyId ?? this.toCurrencyId,
    source: source ?? this.source,
    approval: approval ?? this.approval,
    dateFrom: clearDateFrom ? null : dateFrom ?? this.dateFrom,
    dateTo: clearDateTo ? null : dateTo ?? this.dateTo,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  ExchangeRateListQuery withSort(ExchangeRateSortField f, bool a) => copyWith(
    sortCriteria: SortCriteria.single(
      f,
      direction: a ? SortDirection.ascending : SortDirection.descending,
    ),
    page: 1,
  );
  @override
  List<Object?> get props => [
    search,
    fromCurrencyId,
    toCurrencyId,
    source,
    approval,
    dateFrom,
    dateTo,
    sortCriteria,
    page,
    pageSize,
  ];
}
