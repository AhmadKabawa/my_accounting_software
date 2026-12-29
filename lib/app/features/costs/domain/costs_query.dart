import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

/// Server-side costs list query. Sort fields are deliberately allow-listed.
class CostsQuery extends Equatable implements PagedQuery<CostsQuery> {
  const CostsQuery({
    this.page = 1,
    this.pageSize = 25,
    this.sort = 'updated_at',
    this.ascending = false,
    this.search = '',
    this.currencyId,
  }) : assert(page > 0),
       assert(pageSize > 0),
       assert(
         sort == 'updated_at' ||
             sort == 'product_name' ||
             sort == 'average_cost' ||
             sort == 'last_purchase_cost',
       );

  @override
  final int page;
  @override
  final int pageSize;
  final String sort;
  final bool ascending;
  @override
  final String search;
  final int? currencyId;

  @override
  bool get hasActiveFilters => search.trim().isNotEmpty || currencyId != null;

  @override
  CostsQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  CostsQuery withPage(int value) => copyWith(page: value);

  @override
  CostsQuery cleared() =>
      CostsQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  CostsQuery copyWith({
    int? page,
    int? pageSize,
    String? sort,
    bool? ascending,
    String? search,
    int? currencyId,
    bool clearCurrency = false,
  }) => CostsQuery(
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    search: search ?? this.search,
    currencyId: clearCurrency ? null : currencyId ?? this.currencyId,
  );

  @override
  List<Object?> get props => [
    page,
    pageSize,
    sort,
    ascending,
    search,
    currencyId,
  ];
}
