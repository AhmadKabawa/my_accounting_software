import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';

import 'party_statement.dart';

class StatementQuery extends Equatable implements PagedQuery<StatementQuery> {
  const StatementQuery({
    required this.currencyId,
    required this.period,
    this.search = '',
    this.type,
    this.sort = StatementSort.date,
    this.ascending = true,
    this.page = 1,
    this.pageSize = 25,
  });

  final int currencyId;
  final StatementPeriod period;
  @override
  final String search;
  final String? type;
  final StatementSort sort;
  final bool ascending;
  @override
  final int page, pageSize;

  StatementQuery copyWith({
    int? currencyId,
    StatementPeriod? period,
    String? search,
    String? type,
    bool clearType = false,
    StatementSort? sort,
    bool? ascending,
    int? page,
    int? pageSize,
  }) => StatementQuery(
    currencyId: currencyId ?? this.currencyId,
    period: period ?? this.period,
    search: search ?? this.search,
    type: clearType ? null : type ?? this.type,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  bool get showRunning =>
      sort == StatementSort.date &&
      ascending &&
      type == null &&
      search.trim().isEmpty;

  @override
  bool get hasActiveFilters =>
      type != null ||
      search.trim().isNotEmpty ||
      period != StatementPeriod.thisMonth(DateTime.now());
  @override
  StatementQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  StatementQuery withPage(int value) => copyWith(page: value);
  @override
  StatementQuery cleared() => copyWith(
    search: '',
    clearType: true,
    page: 1,
    period: StatementPeriod.thisMonth(DateTime.now()),
  );

  @override
  List<Object?> get props => [
    currencyId,
    period,
    search,
    type,
    sort,
    ascending,
    page,
    pageSize,
  ];
}
