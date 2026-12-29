import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:equatable/equatable.dart';

enum ReorderStatus { configured, low, exhausted, missing, sufficient }

enum ReorderSort { product, available, shortage }

class ReorderQuery extends Equatable implements PagedQuery<ReorderQuery> {
  const ReorderQuery({
    required this.warehouse,
    this.product,
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.status,
    this.category,
    this.color,
    this.size,
    this.sort = ReorderSort.product,
    this.ascending = true,
  });
  final int? warehouse, product, category, color, size;
  @override
  final String search;
  @override
  final int page, pageSize;
  final ReorderStatus? status;
  final ReorderSort sort;
  final bool ascending;
  ReorderQuery change({
    int? warehouse,
    String? search,
    int? page,
    int? pageSize,
    ReorderStatus? status,
    int? category,
    int? color,
    int? size,
    ReorderSort? sort,
    bool? ascending,
    bool clearStatus = false,
    bool clearCategory = false,
    bool clearColor = false,
    bool clearSize = false,
  }) => ReorderQuery(
    warehouse: warehouse ?? this.warehouse,
    product: product,
    search: search ?? this.search,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    status: clearStatus ? null : status ?? this.status,
    category: clearCategory ? null : category ?? this.category,
    color: clearColor ? null : color ?? this.color,
    size: clearSize ? null : size ?? this.size,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != null ||
      category != null ||
      color != null ||
      size != null;
  @override
  ReorderQuery withPage(int value) => change(page: value);
  @override
  ReorderQuery withSearch(String value) => change(search: value);
  @override
  ReorderQuery cleared() => ReorderQuery(
    warehouse: warehouse,
    product: product,
    pageSize: pageSize,
    sort: sort,
    ascending: ascending,
  );
  @override
  List<Object?> get props => [
    warehouse,
    product,
    search,
    page,
    pageSize,
    status,
    category,
    color,
    size,
    sort,
    ascending,
  ];
}
