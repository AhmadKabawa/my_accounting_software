import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum CategoryStatusFilter {
  all,
  active,
  inactive;

  bool? get isActive => switch (this) {
    CategoryStatusFilter.all => null,
    CategoryStatusFilter.active => true,
    CategoryStatusFilter.inactive => false,
  };
}

enum CategoryLevelFilter { all, roots, leaves }

enum CategoryUsageFilter { all, withProducts, withoutProducts }

enum CategorySortField {
  name,
  sortOrder,
  productCount;

  static CategorySortField? tryParse(String value) => switch (value) {
    'name' => CategorySortField.name,
    'sortOrder' => CategorySortField.sortOrder,
    'productCount' => CategorySortField.productCount,
    _ => null,
  };
}

/// The complete tree is cached; all filters and flat sorting are local.
class CategoryListQuery extends Equatable
    implements PagedQuery<CategoryListQuery> {
  const CategoryListQuery({
    this.search = '',
    this.status = CategoryStatusFilter.all,
    this.level = CategoryLevelFilter.all,
    this.usage = CategoryUsageFilter.all,
    this.sortCriteria = const SortCriteria.single(CategorySortField.sortOrder),
    this.expandedIds,
    this.parentId,
    this.page = 1,
    this.flatPageSize = 25,
  });

  static const treePageSize = 2000;

  @override
  final String search;
  final CategoryStatusFilter status;
  final CategoryLevelFilter level;
  final CategoryUsageFilter usage;
  final SortCriteria<CategorySortField> sortCriteria;
  CategorySortField get sortField => sortCriteria.criteria.first.field;
  bool get sortAscending => sortCriteria.criteria.first.ascending;
  final Set<int>? expandedIds;
  final int? parentId;
  @override
  final int page;
  final int flatPageSize;

  @override
  int get pageSize => hasActiveFilters ? flatPageSize : treePageSize;

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      status != CategoryStatusFilter.all ||
      level != CategoryLevelFilter.all ||
      usage != CategoryUsageFilter.all;

  @override
  CategoryListQuery withSearch(String value) => _copy(search: value);

  @override
  CategoryListQuery withPage(int value) =>
      value == page ? this : _copy(page: value);

  @override
  CategoryListQuery cleared() => CategoryListQuery(
    sortCriteria: sortCriteria,
    expandedIds: expandedIds,
    parentId: parentId,
    flatPageSize: flatPageSize,
  );

  CategoryListQuery withStatus(CategoryStatusFilter value) =>
      status == value ? this : _copy(status: value);

  CategoryListQuery withLevel(CategoryLevelFilter value) =>
      level == value ? this : _copy(level: value);

  CategoryListQuery withUsage(CategoryUsageFilter value) =>
      usage == value ? this : _copy(usage: value);

  CategoryListQuery withSort({
    required CategorySortField field,
    required bool ascending,
  }) => withSortCriteria(
    sortCriteria.promote(
      field,
      ascending ? SortDirection.ascending : SortDirection.descending,
      maxSorts: CategorySortField.values.length,
    ),
  );

  CategoryListQuery withSortCriteria(SortCriteria<CategorySortField> value) =>
      value == sortCriteria ? this : _copy(sortCriteria: value);

  CategoryListQuery withParent(int? value) => value == parentId
      ? this
      : CategoryListQuery(
          search: search,
          status: status,
          level: level,
          usage: usage,
          sortCriteria: sortCriteria,
          expandedIds: expandedIds,
          parentId: value,
          page: 1,
          flatPageSize: flatPageSize,
        );

  CategoryListQuery withExpanded(Set<int>? ids) => CategoryListQuery(
    search: search,
    status: status,
    level: level,
    usage: usage,
    sortCriteria: sortCriteria,
    expandedIds: ids,
    parentId: parentId,
    page: page,
    flatPageSize: flatPageSize,
  );

  CategoryListQuery _copy({
    String? search,
    CategoryStatusFilter? status,
    CategoryLevelFilter? level,
    CategoryUsageFilter? usage,
    CategorySortField? sortField,
    bool? sortAscending,
    SortCriteria<CategorySortField>? sortCriteria,
    int? page,
  }) => CategoryListQuery(
    search: search ?? this.search,
    status: status ?? this.status,
    level: level ?? this.level,
    usage: usage ?? this.usage,
    sortCriteria:
        sortCriteria ?? _updatedSortCriteria(sortField, sortAscending),
    expandedIds: expandedIds,
    parentId: parentId,
    page: page ?? 1,
    flatPageSize: flatPageSize,
  );

  SortCriteria<CategorySortField> _updatedSortCriteria(
    CategorySortField? field,
    bool? ascending,
  ) {
    if (field == null && ascending == null) return sortCriteria;
    return sortCriteria.promote(
      field ?? sortField,
      (ascending ?? sortAscending)
          ? SortDirection.ascending
          : SortDirection.descending,
      maxSorts: CategorySortField.values.length,
    );
  }

  @override
  List<Object?> get props => [
    search,
    status,
    level,
    usage,
    sortCriteria,
    expandedIds,
    parentId,
    page,
    flatPageSize,
  ];
}
