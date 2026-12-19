import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'fabric_type.dart';

enum FabricTypeStatusFilter { all, active, inactive }

enum FabricTypeSortField {
  name('name'),
  code('code'),
  status('is_active');

  const FabricTypeSortField(this.column);
  final String column;
  static FabricTypeSortField? tryParse(String? key) {
    for (final value in values) {
      if (value.name == key) return value;
    }
    return null;
  }
}

class FabricTypeSort extends Equatable {
  const FabricTypeSort(this.field, this.ascending);
  final FabricTypeSortField field;
  final bool ascending;
  @override
  List<Object?> get props => [field, ascending];
}

class FabricTypeListQuery extends Equatable
    implements PagedQuery<FabricTypeListQuery> {
  const FabricTypeListQuery({
    this.search = '',
    this.status = FabricTypeStatusFilter.all,
    this.category,
    this.sortCriteria = const SortCriteria.single(FabricTypeSortField.name),
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final FabricTypeStatusFilter status;
  final FabricCategory? category;
  final SortCriteria<FabricTypeSortField> sortCriteria;
  FabricTypeSortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  @override
  final int page;
  @override
  final int pageSize;
  List<FabricTypeSort> get sorts => [
    for (final criterion in sortCriteria.criteria)
      FabricTypeSort(criterion.field, criterion.ascending),
  ];
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      status != FabricTypeStatusFilter.all ||
      category != null;
  @override
  FabricTypeListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);
  @override
  FabricTypeListQuery withPage(int value) => copyWith(page: value);
  @override
  FabricTypeListQuery cleared() => copyWith(
    search: '',
    status: FabricTypeStatusFilter.all,
    category: null,
    clearCategory: true,
    page: 1,
  );
  FabricTypeListQuery withSorts(List<FabricTypeSort> values) {
    if (values.isEmpty || hasSameSorts(values)) return this;
    return copyWith(
      sortCriteria: SortCriteria.of([
        for (final value in values)
          SortCriterion(
            value.field,
            value.ascending
                ? SortDirection.ascending
                : SortDirection.descending,
          ),
      ]),
      page: 1,
    );
  }

  FabricTypeListQuery withSort(FabricTypeSortField field, bool ascending) =>
      withSorts([
        FabricTypeSort(field, ascending),
        for (final criterion in sorts)
          if (criterion.field != field) criterion,
      ]);

  bool hasSameSorts(List<FabricTypeSort> values) =>
      values.length == sorts.length &&
      values.asMap().entries.every((e) => e.value == sorts[e.key]);
  FabricTypeListQuery copyWith({
    String? search,
    FabricTypeStatusFilter? status,
    FabricCategory? category,
    bool clearCategory = false,
    SortCriteria<FabricTypeSortField>? sortCriteria,
    int? page,
    int? pageSize,
  }) => FabricTypeListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    category: clearCategory ? null : category ?? this.category,
    sortCriteria: sortCriteria ?? this.sortCriteria,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
  @override
  List<Object?> get props => [
    search,
    status,
    category,
    sortCriteria,
    page,
    pageSize,
  ];
}
