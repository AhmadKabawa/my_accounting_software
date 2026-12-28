import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';
import 'ledger_models.dart';

enum LedgerKind { journal, period }

String ledgerDate(DateTime date) => date.toIso8601String().split('T').first;

class LedgerQuery extends Equatable implements PagedQuery<LedgerQuery> {
  const LedgerQuery({
    this.search = '', this.page = 1, this.pageSize = 20,
    this.sort = LedgerSort.date, this.ascending = false,
    this.status, this.periodId, this.branchId, this.source,
    this.start, this.end, this.year,
  });

  @override
  final String search;
  @override
  final int page, pageSize;
  final LedgerSort sort;
  final bool ascending;
  final String? status, source;
  // Branch 0 is the explicit global filter; null is the authorized scope.
  final int? periodId, branchId, year;
  final DateTime? start, end;

  static const _keep = Object();

  LedgerQuery copyWith({
    String? search, int? page, int? pageSize, LedgerSort? sort,
    bool? ascending, Object? status = _keep, Object? source = _keep,
    Object? periodId = _keep, Object? branchId = _keep,
    Object? start = _keep, Object? end = _keep, Object? year = _keep,
  }) => LedgerQuery(
    search: search ?? this.search, page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize, sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    status: identical(status, _keep) ? this.status : status as String?,
    source: identical(source, _keep) ? this.source : source as String?,
    periodId: identical(periodId, _keep) ? this.periodId : periodId as int?,
    branchId: identical(branchId, _keep) ? this.branchId : branchId as int?,
    start: identical(start, _keep) ? this.start : start as DateTime?,
    end: identical(end, _keep) ? this.end : end as DateTime?,
    year: identical(year, _keep) ? this.year : year as int?,
  );

  @override
  bool get hasActiveFilters => search.trim().isNotEmpty || status != null ||
      source != null || periodId != null || branchId != null ||
      start != null || end != null || year != null;

  @override
  LedgerQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  LedgerQuery withPage(int value) => copyWith(page: value);
  @override
  LedgerQuery cleared() => LedgerQuery(sort: sort, ascending: ascending,
      pageSize: pageSize);

  @override
  List<Object?> get props => [search, page, pageSize, sort, ascending, status,
    source, periodId, branchId, start, end, year];

  static int? _positive(String? value) {
    final id = int.tryParse(value ?? '');
    return id != null && id > 0 ? id : null;
  }

  static DateTime? _date(String? value) {
    if (value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
    final date = DateTime.tryParse(value);
    return date != null && ledgerDate(date) == value ? date : null;
  }

  factory LedgerQuery.fromUri(Map<String, String> params, LedgerKind kind) {
    final journal = kind == LedgerKind.journal;
    final statuses = journal
        ? JournalStatus.values.map((v) => v.name.toUpperCase())
        : PeriodStatus.values.map((v) => v.name.toUpperCase());
    final start = _date(params['from']);
    final end = _date(params['to']);
    final year = _positive(params['year']);
    return LedgerQuery(
      search: params['q'] ?? '',
      sort: journal && params['sort'] == 'number' ? LedgerSort.number
          : !journal && params['sort'] == 'name' ? LedgerSort.name : LedgerSort.date,
      ascending: params['asc'] == '1',
      status: statuses.contains(params['status']) ? params['status'] : null,
      periodId: journal ? _positive(params['period']) : null,
      branchId: journal ? params['branch'] == 'global' ? 0 : _positive(params['branch']) : null,
      source: journal && journalSourceTypes.contains(params['source']) ? params['source'] : null,
      start: journal && (start == null || end == null || !start.isAfter(end)) ? start : null,
      end: journal && (start == null || end == null || !start.isAfter(end)) ? end : null,
      year: !journal && year != null && year >= 1 && year <= 9998 ? year : null,
    );
  }

  Map<String, String> get parameters => {
    if (search.isNotEmpty) 'q': search,
    if (sort != LedgerSort.date) 'sort': sort.name,
    if (ascending) 'asc': '1',
    if (status != null) 'status': status!,
    if (periodId != null) 'period': '$periodId',
    if (branchId != null) 'branch': branchId == 0 ? 'global' : '$branchId',
    if (source != null) 'source': source!,
    if (start != null) 'from': ledgerDate(start!),
    if (end != null) 'to': ledgerDate(end!),
    if (year != null) 'year': '$year',
  };
}
