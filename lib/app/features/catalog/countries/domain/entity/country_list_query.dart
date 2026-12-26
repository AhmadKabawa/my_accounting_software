import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum CountryStatusFilter { all, active, inactive }

enum CountrySort { name, code }

class CountryListQuery extends Equatable
    implements PagedQuery<CountryListQuery> {
  const CountryListQuery({
    this.search = '',
    this.status = CountryStatusFilter.all,
    this.sort = CountrySort.name,
    this.ascending = true,
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final CountryStatusFilter status;
  final CountrySort sort;
  final bool ascending;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty || status != CountryStatusFilter.all;

  @override
  CountryListQuery withSearch(String value) => copyWith(search: value, page: 1);

  @override
  CountryListQuery withPage(int value) => copyWith(page: value);

  @override
  CountryListQuery cleared() =>
      CountryListQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  CountryListQuery copyWith({
    String? search,
    CountryStatusFilter? status,
    CountrySort? sort,
    bool? ascending,
    int? page,
    int? pageSize,
  }) => CountryListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, status, sort, ascending, page, pageSize];
}
