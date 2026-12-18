import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

class CostsHistoryQuery extends Equatable
    implements PagedQuery<CostsHistoryQuery> {
  const CostsHistoryQuery({
    this.page = 1,
    this.pageSize = 25,
    this.search = '',
    this.targetType,
    this.from,
    this.to,
  });

  @override
  final int page;
  @override
  final int pageSize;
  @override
  final String search;
  final String? targetType;
  final DateTime? from;
  final DateTime? to;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty || targetType != null || from != null || to != null;

  @override
  CostsHistoryQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  CostsHistoryQuery withPage(int value) => copyWith(page: value);

  @override
  CostsHistoryQuery cleared() => CostsHistoryQuery(pageSize: pageSize);

  CostsHistoryQuery copyWith({
    int? page,
    int? pageSize,
    String? search,
    String? targetType,
    DateTime? from,
    DateTime? to,
    bool clearTargetType = false,
    bool clearFrom = false,
    bool clearTo = false,
  }) => CostsHistoryQuery(
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    search: search ?? this.search,
    targetType: clearTargetType ? null : targetType ?? this.targetType,
    from: clearFrom ? null : from ?? this.from,
    to: clearTo ? null : to ?? this.to,
  );

  @override
  List<Object?> get props => [page, pageSize, search, targetType, from, to];
}
