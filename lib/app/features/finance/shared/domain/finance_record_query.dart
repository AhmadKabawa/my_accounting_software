import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

class FinanceRecordQuery<S extends Enum, F extends Enum> extends Equatable
    implements PagedQuery<FinanceRecordQuery<S, F>> {
  const FinanceRecordQuery({
    required this.sort,
    this.ascending = false,
    this.filter,
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
  });

  final S sort;
  final F? filter;
  final bool ascending;
  @override
  final String search;
  @override
  final int page, pageSize;
  @override
  bool get hasActiveFilters => search.isNotEmpty || filter != null;

  FinanceRecordQuery<S, F> copyWith({
    S? sort,
    bool? ascending,
    F? filter,
    bool clearFilter = false,
    String? search,
    int? page,
    int? pageSize,
  }) => FinanceRecordQuery(
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    filter: clearFilter ? null : filter ?? this.filter,
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  FinanceRecordQuery<S, F> withPage(int value) => copyWith(page: value);
  @override
  FinanceRecordQuery<S, F> withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  FinanceRecordQuery<S, F> cleared() =>
      copyWith(search: '', clearFilter: true, page: 1);

  Map<String, Object?> get parameters => {
    'p_search': search.trim(),
    'p_filter': filter?.name,
    'p_sort': sort.name,
    'p_ascending': ascending,
    'p_page': page,
    'p_limit': pageSize,
  };

  PaginatedResult<T> paginate<T>(List<T> rows, {int? serverCount}) {
    final count = serverCount ?? rows.length;
    return PaginatedResult(
      items: serverCount != null
          ? rows
          : rows.skip((page - 1) * pageSize).take(pageSize).toList(),
      totalCount: count,
      currentPage: page,
      totalPages: (count + pageSize - 1) ~/ pageSize,
    );
  }

  @override
  List<Object?> get props => [sort, ascending, filter, search, page, pageSize];
}
