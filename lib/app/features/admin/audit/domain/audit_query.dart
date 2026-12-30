import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';

class AuditQuery extends Equatable implements PagedQuery<AuditQuery> {
  const AuditQuery({
    this.page = 1,
    this.pageSize = 25,
    this.search = '',
    this.kind,
    this.start,
    this.end,
    this.sort = 'date',
    this.ascending = false,
    this.user,
    this.entity,
  });
  @override
  final int page, pageSize;
  @override
  final String search;
  final String? kind;
  final DateTime? start, end;
  final String sort;
  final bool ascending;
  final String? user, entity;
  AuditQuery change({
    int page = 1,
    int? pageSize,
    String? search,
    (String?,)? kind,
    (DateTime?, DateTime?)? dates,
    String? sort,
    bool? ascending,
    (String?,)? user,
    (String?,)? entity,
  }) => AuditQuery(
    page: page,
    pageSize: pageSize ?? this.pageSize,
    search: search ?? this.search,
    kind: kind == null ? this.kind : kind.$1,
    start: dates == null ? start : dates.$1,
    end: dates == null ? end : dates.$2,
    user: user == null ? this.user : user.$1,
    entity: entity == null ? this.entity : entity.$1,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      kind != null ||
      start != null ||
      user != null ||
      entity != null;
  @override
  AuditQuery withSearch(String value) => change(search: value);
  @override
  AuditQuery withPage(int value) => change(page: value);
  @override
  AuditQuery cleared() =>
      AuditQuery(pageSize: pageSize, sort: sort, ascending: ascending);
  @override
  List<Object?> get props => [
    page,
    pageSize,
    search,
    kind,
    start,
    end,
    sort,
    ascending,
    user,
    entity,
  ];
}
