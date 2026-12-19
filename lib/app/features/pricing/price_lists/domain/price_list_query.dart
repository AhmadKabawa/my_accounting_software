import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PriceListTypeFilter { all, retail, wholesale, special }

enum PriceListStatusFilter { all, active, inactive }

class PriceListQuery extends Equatable implements PagedQuery<PriceListQuery> {
  const PriceListQuery({
    this.search = '',
    this.type = PriceListTypeFilter.all,
    this.status = PriceListStatusFilter.all,
    this.showMerged = false,
    this.sort = 'name',
    this.ascending = true,
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final PriceListTypeFilter type;
  final PriceListStatusFilter status;
  final bool showMerged;
  final String sort;
  final bool ascending;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      type != PriceListTypeFilter.all ||
      status != PriceListStatusFilter.all ||
      showMerged;

  @override
  PriceListQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  PriceListQuery withPage(int value) => copyWith(page: value);
  @override
  PriceListQuery cleared() =>
      PriceListQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  PriceListQuery copyWith({
    String? search,
    PriceListTypeFilter? type,
    PriceListStatusFilter? status,
    bool? showMerged,
    String? sort,
    bool? ascending,
    int? page,
    int? pageSize,
  }) => PriceListQuery(
    search: search ?? this.search,
    type: type ?? this.type,
    status: status ?? this.status,
    showMerged: showMerged ?? this.showMerged,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [
    search,
    type,
    status,
    sort,
    ascending,
    page,
    pageSize,
    showMerged,
  ];
}
