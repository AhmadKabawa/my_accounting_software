import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'care_instruction.dart';

enum CareInstructionStatusFilter { all, active, inactive }

enum CareInstructionSortField {
  name('name'),
  type('care_type'),
  status('is_active');

  const CareInstructionSortField(this.column);
  final String column;
  static CareInstructionSortField? tryParse(String? value) {
    for (final field in values) {
      if (field.name == value) return field;
    }
    return null;
  }
}

class CareInstructionSort extends Equatable {
  const CareInstructionSort(this.field, this.ascending);
  final CareInstructionSortField field;
  final bool ascending;
  @override
  List<Object?> get props => [field, ascending];
}

class CareInstructionListQuery extends Equatable
    implements PagedQuery<CareInstructionListQuery> {
  const CareInstructionListQuery({
    this.search = '',
    this.status = CareInstructionStatusFilter.all,
    this.careType,
    this.sortField = CareInstructionSortField.name,
    this.sortAscending = true,
    this.thenSorts = const [],
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final CareInstructionStatusFilter status;
  final CareType? careType;
  final CareInstructionSortField sortField;
  final bool sortAscending;
  final List<CareInstructionSort> thenSorts;
  @override
  final int page;
  @override
  final int pageSize;
  List<CareInstructionSort> get sorts => [
    CareInstructionSort(sortField, sortAscending),
    ...thenSorts,
  ];
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != CareInstructionStatusFilter.all ||
      careType != null;
  @override
  CareInstructionListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  CareInstructionListQuery withPage(int value) => copyWith(page: value);
  @override
  CareInstructionListQuery cleared() => copyWith(
    search: '',
    status: CareInstructionStatusFilter.all,
    careType: null,
    clearCareType: true,
    page: 1,
  );
  CareInstructionListQuery withSorts(List<CareInstructionSort> values) {
    if (values.isEmpty || hasSameSorts(values)) return this;
    return copyWith(
      sortField: values.first.field,
      sortAscending: values.first.ascending,
      thenSorts: values.skip(1).toList(),
      page: 1,
    );
  }

  bool hasSameSorts(List<CareInstructionSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((e) => e.value == sorts[e.key]);
  CareInstructionListQuery copyWith({
    String? search,
    CareInstructionStatusFilter? status,
    CareType? careType,
    bool clearCareType = false,
    CareInstructionSortField? sortField,
    bool? sortAscending,
    List<CareInstructionSort>? thenSorts,
    int? page,
    int? pageSize,
  }) => CareInstructionListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    careType: clearCareType ? null : careType ?? this.careType,
    sortField: sortField ?? this.sortField,
    sortAscending: sortAscending ?? this.sortAscending,
    thenSorts: thenSorts ?? this.thenSorts,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  @override
  List<Object?> get props => [
    search,
    status,
    careType,
    sortField,
    sortAscending,
    thenSorts,
    page,
    pageSize,
  ];
}
