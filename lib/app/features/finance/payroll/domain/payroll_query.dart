import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PayrollSort { name, dueDate, status }

enum PayrollFilter { accrued, outstanding }

class PayrollQuery extends Equatable implements PagedQuery<PayrollQuery> {
  const PayrollQuery({
    this.month,
    this.employee,
    this.search = '',
    this.filter,
    this.sort = PayrollSort.name,
    this.ascending = true,
    this.page = 1,
    this.pageSize = 25,
  });

  final DateTime? month;
  final int? employee;
  @override
  final String search;
  final PayrollFilter? filter;
  final PayrollSort sort;
  final bool ascending;
  @override
  final int page, pageSize;

  @override
  bool get hasActiveFilters => search.isNotEmpty || filter != null;

  PayrollQuery copyWith({
    DateTime? month,
    String? search,
    PayrollFilter? filter,
    bool clearFilter = false,
    PayrollSort? sort,
    bool? ascending,
    int? page,
    int? pageSize,
  }) => PayrollQuery(
    month: month ?? this.month,
    employee: employee,
    search: search ?? this.search,
    filter: clearFilter ? null : filter ?? this.filter,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  PayrollQuery withPage(int value) => copyWith(page: value);
  @override
  PayrollQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  PayrollQuery cleared() => copyWith(search: '', clearFilter: true, page: 1);

  @override
  List<Object?> get props => [
    month,
    employee,
    search,
    filter,
    sort,
    ascending,
    page,
    pageSize,
  ];
}
