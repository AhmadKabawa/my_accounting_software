import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';
import 'stock_transfer.dart';

enum TransferSort { date, number }
enum TransferDirection { outgoing, incoming }

class TransferQuery extends Equatable implements PagedQuery<TransferQuery> {
  const TransferQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.status,
    this.from,
    this.to,
    this.direction,
    this.start,
    this.end,
    this.sort = TransferSort.date,
    this.ascending = false,
  });
  @override
  final String search;
  @override
  final int page, pageSize;
  final TransferStatus? status;
  final int? from, to;
  final TransferDirection? direction;
  final DateTime? start, end;
  final TransferSort sort;
  final bool ascending;

  TransferQuery change({
    String? search,
    int? page,
    int? pageSize,
    TransferStatus? status,
    int? from,
    int? to,
    TransferDirection? direction,
    DateTime? start,
    DateTime? end,
    TransferSort? sort,
    bool? ascending,
    bool clearStatus = false,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearDirection = false,
    bool clearDate = false,
  }) => TransferQuery(
    search: search ?? this.search,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    status: clearStatus ? null : status ?? this.status,
    from: clearFrom ? null : from ?? this.from,
    to: clearTo ? null : to ?? this.to,
    direction: clearDirection ? null : direction ?? this.direction,
    start: clearDate ? null : start ?? this.start,
    end: clearDate ? null : end ?? this.end,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != null || from != null || to != null ||
      direction != null || start != null || end != null;
  @override
  TransferQuery withSearch(String value) => change(search: value);
  @override
  TransferQuery withPage(int value) => change(page: value);
  @override
  TransferQuery cleared() => TransferQuery(
    pageSize: pageSize, sort: sort, ascending: ascending,
  );

  Map<String, String> get uriParameters => {
    if (search.isNotEmpty) 'q': search,
    if (status != null) 'status': status!.code,
    if (from != null) 'from': '$from',
    if (to != null) 'to': '$to',
    if (direction != null) 'direction': direction!.name,
    if (start != null) 'start': start!.toIso8601String(),
    if (end != null) 'end': end!.toIso8601String(),
    if (sort != TransferSort.date) 'sort': sort.name,
    if (ascending) 'asc': 'true',
  };

  factory TransferQuery.fromUri(Map<String, String> p) {
    final start = DateTime.tryParse(p['start'] ?? '');
    final end = DateTime.tryParse(p['end'] ?? '');
    return TransferQuery(
      search: p['q'] ?? '',
      status: TransferStatus.values.where((s) => s.code == p['status']).firstOrNull,
      from: int.tryParse(p['from'] ?? ''),
      to: int.tryParse(p['to'] ?? ''),
      direction: TransferDirection.values.where((d) => d.name == p['direction']).firstOrNull,
      start: start,
      end: end != null && (start == null || !end.isBefore(start)) ? end : start,
      sort: TransferSort.values.where((s) => s.name == p['sort']).firstOrNull ?? TransferSort.date,
      ascending: p['asc'] == 'true',
    );
  }

  @override
  List<Object?> get props => [
    search,page,pageSize,status,from,to,direction,start,end,sort,ascending,
  ];
}
