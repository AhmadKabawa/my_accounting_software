import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PosListSort { date, reference, opened, closed }

final class PosListQuery extends Equatable implements PagedQuery<PosListQuery> {
  const PosListQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = AppConfig.defaultPageSize,
    required this.sort,
    this.ascending = false,
    this.from,
    this.through,
    this.cashier,
    this.terminal,
    this.status,
  });

  @override
  final String search;
  @override
  final int page, pageSize;
  final PosListSort sort;
  final bool ascending;
  final DateTime? from, through;
  final String? cashier, status;
  final int? terminal;

  int get offset => (page - 1) * pageSize;
  String get order => '${sort.name}_${ascending ? 'asc' : 'desc'}';

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      from != null ||
      through != null ||
      cashier != null ||
      terminal != null ||
      status != null;

  @override
  PosListQuery cleared() =>
      PosListQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  @override
  PosListQuery withPage(int value) => copyWith(page: value);

  @override
  PosListQuery withSearch(String value) => copyWith(search: value);

  PosListQuery copyWith({
    String? search,
    int page = 1,
    int? pageSize,
    PosListSort? sort,
    bool? ascending,
    DateTime? from,
    DateTime? through,
    bool changeDates = false,
    String? cashier,
    bool changeCashier = false,
    int? terminal,
    bool changeTerminal = false,
    String? status,
    bool changeStatus = false,
  }) => PosListQuery(
    search: search ?? this.search,
    page: page,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    from: changeDates ? from : this.from,
    through: changeDates ? through : this.through,
    cashier: changeCashier ? cashier : this.cashier,
    terminal: changeTerminal ? terminal : this.terminal,
    status: changeStatus ? status : this.status,
  );

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    sort,
    ascending,
    from,
    through,
    cashier,
    terminal,
    status,
  ];
}
