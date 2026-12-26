import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import 'payroll.dart';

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

  /// Legacy get_payroll is a complete month snapshot, so a filtered legacy
  /// page can be projected without counting or sorting a partial page.
  PaginatedResult<PayrollEmployee> pageSnapshot(PayrollData data) {
    final term = search.trim().toLowerCase();
    final matched =
        data.employees.where((row) {
          final matches =
              row.name.toLowerCase().contains(term) ||
              row.id.toString() == term;
          return (employee == null || row.id == employee) &&
              matches &&
              switch (filter) {
                PayrollFilter.accrued => row.accrual != null,
                PayrollFilter.outstanding =>
                  row.accrual?.remaining.isPositive ?? false,
                null => true,
              };
        }).toList()..sort((a, b) {
          final order = switch (sort) {
            PayrollSort.name => a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            ),
            PayrollSort.status => _status(a).compareTo(_status(b)),
            PayrollSort.dueDate => (a.accrual?.due ?? DateTime(9999)).compareTo(
              b.accrual?.due ?? DateTime(9999),
            ),
          };
          return order == 0
              ? a.id.compareTo(b.id)
              : ascending
              ? order
              : -order;
        });
    return PaginatedResult(
      items: matched.skip((page - 1) * pageSize).take(pageSize).toList(),
      totalCount: matched.length,
      currentPage: page,
      totalPages: (matched.length + pageSize - 1) ~/ pageSize,
    );
  }

  static int _status(PayrollEmployee row) => row.accrual == null
      ? 2
      : row.accrual!.remaining.isPositive
      ? 0
      : 1;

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
