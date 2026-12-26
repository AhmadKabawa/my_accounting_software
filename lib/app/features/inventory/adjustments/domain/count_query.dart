import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'stock_adjustment.dart';

enum AdjustmentOrder { date, number, status }

class CountQuery extends Equatable implements PagedQuery<CountQuery> {
  const CountQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.status,
    this.warehouse,
    this.reasons = const [],
    this.reversal,
    this.from,
    this.through,
    this.sort = AdjustmentOrder.date,
    this.ascending = false,
  });
  @override
  final String search;
  @override
  final int page, pageSize;
  final String? status;
  final int? warehouse;
  final List<CountReason> reasons;
  final bool? reversal;
  final DateTime? from, through;
  final AdjustmentOrder sort;
  final bool ascending;
  CountQuery change({
    String? search,
    int? page,
    int? pageSize,
    String? status,
    int? warehouse,
    List<CountReason>? reasons,
    bool? reversal,
    DateTime? from,
    DateTime? through,
    AdjustmentOrder? sort,
    bool? ascending,
    bool clearStatus = false,
    bool clearWarehouse = false,
    bool clearReversal = false,
    bool clearDate = false,
  }) => CountQuery(
    search: search ?? this.search,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    status: clearStatus ? null : status ?? this.status,
    warehouse: clearWarehouse ? null : warehouse ?? this.warehouse,
    reasons: reasons ?? this.reasons,
    reversal: clearReversal ? null : reversal ?? this.reversal,
    from: clearDate ? null : from ?? this.from,
    through: clearDate ? null : through ?? this.through,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != null ||
      warehouse != null ||
      reasons.isNotEmpty ||
      reversal != null ||
      from != null ||
      through != null;
  @override
  CountQuery withSearch(String value) => change(search: value);
  @override
  CountQuery withPage(int value) => change(page: value);
  @override
  CountQuery cleared() =>
      CountQuery(pageSize: pageSize, sort: sort, ascending: ascending);
  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    status,
    warehouse,
    reasons,
    reversal,
    from,
    through,
    sort,
    ascending,
  ];
}
