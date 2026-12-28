import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';

import 'purchase_return.dart';

enum ReturnSort { date, number }

class ReturnQuery extends Equatable implements PagedQuery<ReturnQuery> {
  const ReturnQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.status,
    this.supplier,
    this.branch,
    this.settlement,
    this.start,
    this.end,
    this.sort = ReturnSort.date,
    this.ascending = false,
  });

  @override
  final String search;
  @override
  final int page, pageSize;
  final ReturnStatus? status;
  final int? supplier, branch;
  final ReturnSettlement? settlement;
  final DateTime? start, end;
  final ReturnSort sort;
  final bool ascending;

  ReturnQuery change({
    String? search,
    int? page,
    int? pageSize,
    ReturnSort? sort,
    bool? ascending,
    (ReturnStatus?,)? status,
    (int?,)? supplier,
    (int?,)? branch,
    (ReturnSettlement?,)? settlement,
    (DateTime?, DateTime?)? dates,
  }) => ReturnQuery(
    search: search ?? this.search,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    status: status == null ? this.status : status.$1,
    supplier: supplier == null ? this.supplier : supplier.$1,
    branch: branch == null ? this.branch : branch.$1,
    settlement: settlement == null ? this.settlement : settlement.$1,
    start: dates == null ? start : dates.$1,
    end: dates == null ? end : dates.$2,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != null ||
      supplier != null ||
      branch != null ||
      settlement != null ||
      start != null ||
      end != null;
  @override
  ReturnQuery withSearch(String value) => change(search: value);
  @override
  ReturnQuery withPage(int value) => change(page: value);
  @override
  ReturnQuery cleared() =>
      ReturnQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  Map<String, String> get parameters => {
    if (search.isNotEmpty) 'q': search,
    if (status != null) 'status': status!.code,
    if (supplier != null) 'supplier': '$supplier',
    if (branch != null) 'branch': '$branch',
    if (settlement != null) 'settlement': settlement!.code,
    if (start != null) 'start': start!.toIso8601String(),
    if (end != null) 'end': end!.toIso8601String(),
    if (sort != ReturnSort.date) 'sort': sort.name,
    if (ascending) 'asc': 'true',
  };

  factory ReturnQuery.fromUri(Map<String, String> p) {
    final start = DateTime.tryParse(p['start'] ?? '');
    final end = DateTime.tryParse(p['end'] ?? '');
    return ReturnQuery(
      search: p['q'] ?? '',
      status: ReturnStatus.values
          .where((v) => v.code == p['status'])
          .firstOrNull,
      supplier: int.tryParse(p['supplier'] ?? ''),
      branch: int.tryParse(p['branch'] ?? ''),
      settlement: ReturnSettlement.values
          .where((v) => v.code == p['settlement'])
          .firstOrNull,
      start: start,
      end: end == null || start == null || !end.isBefore(start) ? end : start,
      sort:
          ReturnSort.values.where((v) => v.name == p['sort']).firstOrNull ??
          ReturnSort.date,
      ascending: p['asc'] == 'true',
    );
  }

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    status,
    supplier,
    branch,
    settlement,
    start,
    end,
    sort,
    ascending,
  ];
}
