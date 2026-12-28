import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';

enum SalesSort { date, amount }

final class SalesQuery extends Equatable implements PagedQuery<SalesQuery> {
  const SalesQuery({
    required this.returns,
    required this.pageSize,
    this.page = 1,
    this.search = '',
    this.sort = SalesSort.date,
    this.ascending = false,
    this.filters = const {},
    this.scope = const {},
    this.from,
    this.to,
  });

  final bool returns;
  @override
  final int pageSize;
  @override
  final int page;
  @override
  final String search;
  final SalesSort sort;
  final bool ascending;
  final Map<SalesFilter, SalesFilterOption> filters;
  final Map<SalesFilter, SalesFilterOption> scope;

  Map<SalesFilter, SalesFilterOption> get effectiveFilters => {
    ...filters,
    ...scope,
  };
  final DateTime? from;
  final DateTime? to;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      filters.isNotEmpty ||
      from != null ||
      to != null;

  @override
  SalesQuery withSearch(String value) => _copy(search: value);

  @override
  SalesQuery withPage(int value) => _copy(page: value);

  @override
  SalesQuery cleared() => SalesQuery(
    returns: returns,
    pageSize: pageSize,
    sort: sort,
    ascending: ascending,
    scope: scope,
  );

  SalesQuery withSort(SalesSort sort, bool ascending) =>
      _copy(sort: sort, ascending: ascending);

  SalesQuery withSize(int size) => _copy(pageSize: size);

  SalesQuery withFilter(SalesFilter filter, SalesFilterOption? option) => _copy(
    filters: {...filters, if (option != null) filter: option}
      ..removeWhere((key, _) => option == null && key == filter),
  );

  SalesQuery withDates(DateTime? from, DateTime? to) => SalesQuery(
    returns: returns,
    pageSize: pageSize,
    search: search,
    sort: sort,
    ascending: ascending,
    filters: filters,
    scope: scope,
    from: from,
    to: to,
  );

  SalesQuery _copy({
    int page = 1,
    int? pageSize,
    String? search,
    SalesSort? sort,
    bool? ascending,
    Map<SalesFilter, SalesFilterOption>? filters,
  }) => SalesQuery(
    returns: returns,
    page: page,
    pageSize: pageSize ?? this.pageSize,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    filters: filters ?? this.filters,
    scope: scope,
    from: from,
    to: to,
  );

  @override
  List<Object?> get props => [
    returns,
    pageSize,
    page,
    search,
    sort,
    ascending,
    filters,
    scope,
    from,
    to,
  ];
}
