import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';

class CashCountQuery extends Equatable implements PagedQuery<CashCountQuery> {
  const CashCountQuery({
    this.page = 1,
    this.pageSize = 25,
    this.search = '',
    this.kind,
    this.accountId,
    this.start,
    this.end,
    this.sort = 'date',
    this.ascending = false,
  });
  @override
  final int page, pageSize;
  @override
  final String search;
  final String? kind;
  final int? accountId;
  final DateTime? start, end;
  final String sort;
  final bool ascending;

  CashCountQuery change({
    int page = 1,
    int? pageSize,
    String? search,
    (String?,)? kind,
    (int?,)? accountId,
    (DateTime?, DateTime?)? dates,
    String? sort,
    bool? ascending,
  }) => CashCountQuery(
    page: page,
    pageSize: pageSize ?? this.pageSize,
    search: search ?? this.search,
    kind: kind == null ? this.kind : kind.$1,
    accountId: accountId == null ? this.accountId : accountId.$1,
    start: dates == null ? start : dates.$1,
    end: dates == null ? end : dates.$2,

    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || kind != null || accountId != null || start != null;
  @override
  CashCountQuery withSearch(String value) => change(search: value);
  @override
  CashCountQuery withPage(int value) => change(page: value);
  @override
  CashCountQuery cleared() =>
      CashCountQuery(pageSize: pageSize, sort: sort, ascending: ascending);
  @override
  List<Object?> get props => [
    page,
    pageSize,
    search,
    kind,
    accountId,
    start,
    end,
    sort,
    ascending,
  ];
}
