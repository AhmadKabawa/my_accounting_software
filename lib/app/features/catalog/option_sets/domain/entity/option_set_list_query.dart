import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum OptionSetStatusFilter { all, active, inactive }

enum OptionSetSortField {
  name('name'),
  optionCount('options.count');

  const OptionSetSortField(this.column);
  final String column;
  static OptionSetSortField? tryParse(String? value) {
    for (final field in values) {
      if (field.name == value) return field;
    }
    return null;
  }
}

class OptionSetListQuery extends Equatable
    implements PagedQuery<OptionSetListQuery> {
  const OptionSetListQuery({
    this.search = '',
    this.status = OptionSetStatusFilter.all,
    this.page = 1,
    this.pageSize = 25,
    this.sortField = OptionSetSortField.name,
    this.sortAscending = true,
  });
  @override
  final String search;
  final OptionSetStatusFilter status;
  @override
  final int page;
  @override
  final int pageSize;
  final OptionSetSortField sortField;
  final bool sortAscending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || status != OptionSetStatusFilter.all;
  @override
  OptionSetListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  OptionSetListQuery withPage(int value) => copyWith(page: value);
  @override
  OptionSetListQuery cleared() => OptionSetListQuery(pageSize: pageSize);
  OptionSetListQuery copyWith({
    String? search,
    OptionSetStatusFilter? status,
    int? page,
    int? pageSize,
    OptionSetSortField? sortField,
    bool? sortAscending,
  }) => OptionSetListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sortField: sortField ?? this.sortField,
    sortAscending: sortAscending ?? this.sortAscending,
  );
  OptionSetListQuery withSort(OptionSetSortField field, bool ascending) =>
      copyWith(sortField: field, sortAscending: ascending, page: 1);
  @override
  List<Object?> get props => [
    search,
    status,
    page,
    pageSize,
    sortField,
    sortAscending,
  ];
}
