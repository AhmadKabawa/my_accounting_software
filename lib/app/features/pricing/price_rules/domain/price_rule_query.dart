import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PriceRuleSort { priority, name }

enum PriceRuleStatusFilter { all, draft, active, disabled }

class PriceRuleQuery extends Equatable implements PagedQuery<PriceRuleQuery> {
  const PriceRuleQuery({
    this.search = '',
    this.priceListId,
    this.priceListName,
    this.status = PriceRuleStatusFilter.all,
    this.sort,
    this.ascending = true,
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final int? priceListId;
  final String? priceListName;
  final PriceRuleStatusFilter status;
  final PriceRuleSort? sort;
  final bool ascending;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      priceListId != null ||
      status != PriceRuleStatusFilter.all;

  @override
  PriceRuleQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  PriceRuleQuery withPage(int value) => copyWith(page: value);

  @override
  PriceRuleQuery cleared() =>
      PriceRuleQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  PriceRuleQuery copyWith({
    String? search,
    int? priceListId,
    String? priceListName,
    bool clearPriceList = false,
    PriceRuleStatusFilter? status,
    PriceRuleSort? sort,
    bool clearSort = false,
    bool? ascending,
    int? page,
    int? pageSize,
  }) => PriceRuleQuery(
    search: search ?? this.search,
    priceListId: clearPriceList ? null : priceListId ?? this.priceListId,
    priceListName: clearPriceList ? null : priceListName ?? this.priceListName,
    status: status ?? this.status,
    sort: clearSort ? null : sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [
    search,
    priceListId,
    priceListName,
    status,
    sort,
    ascending,
    page,
    pageSize,
  ];
}
