import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_list_query.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_node.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/cubit/categories_list/categories_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/cubit/categories_list/categories_list_effect.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/categories_filter_bar.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/category_stats_bar.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/categories_data_section.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/routing/categories_routes.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/dialogs/category_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

CrudListConfig<
  CategoryNode,
  CategoryListQuery,
  CategoriesListCubit,
  CategoriesListEffect
>
categoriesListConfig({int? initialParentId}) => CrudListConfig(
  screenId: 'catalog.categories',
  titleKey: CategoriesKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: CategoriesKeys.searchHint,
  addLabelKey: CategoriesKeys.add,
  createCubit: () {
    final cubit = sl<CategoriesListCubit>();
    cubit.setParentId(initialParentId);
    return cubit;
  },
  rowId: (node) => node.id,
  itemLabel: (node) => node.category.name,
  sort: CrudSortConfig<CategoryListQuery, CategoriesListCubit>(
    optionsForQuery: (_) => CategoriesFilterBar.sortOptions,
    current: (query) => [
      for (final criterion in query.sortCriteria.criteria)
        FilterBarSort(criterion.field.name, criterion.ascending),
    ],
    tableKey: (query) => query.sortCriteria.criteria.first.field.name,
    tableAscending: (query) => query.sortCriteria.criteria.first.ascending,
    apply: (cubit, sorts) {
      if (sorts.isEmpty) return;
      cubit.setSortCriteria(
        SortCriteria.of([
          for (final sort in sorts)
            if (CategorySortField.tryParse(sort.key) case final field?)
              SortCriterion(
                field,
                sort.ascending
                    ? SortDirection.ascending
                    : SortDirection.descending,
              ),
        ]),
      );
    },
    applyTable: (cubit, sort) {
      final field = CategorySortField.tryParse(sort.key);
      if (field != null) cubit.setSort(field, sort.ascending);
    },
  ),
  filterControls: (slot) => CategoriesFilterBar.controls(
    slot.context,
    slot.state.query,
    onStatusChanged: slot.cubit.setStatus,
    onLevelChanged: slot.cubit.setLevel,
    onUsageChanged: slot.cubit.setUsage,
  ),
  activeFilters: (slot) => CategoriesFilterBar.activeFilters(
    slot.context,
    slot.state.query,
    onSearchChanged: slot.cubit.searchChanged,
    onStatusChanged: slot.cubit.setStatus,
    onLevelChanged: slot.cubit.setLevel,
    onUsageChanged: slot.cubit.setUsage,
  ),
  breadcrumb: (context) {
    final cubit = context.read<CategoriesListCubit>();
    final tree = cubit.tree;
    final parentId = cubit.state.query.parentId;
    final ancestorIds = parentId == null || tree == null
        ? const <int>[]
        : [...tree.ancestorIds(parentId), parentId];
    return AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: NavKeys.catalog,
          onTap: () => context.go(CatalogRoutes.hub.path),
        ),
        AppBreadcrumbItem(
          label: CategoriesKeys.title,
          onTap: () {
            cubit.setParentId(null);
            context.go(CategoriesRoutes.categories.path);
          },
        ),
        for (final id in ancestorIds)
          if (tree?.byId(id) case final category?)
            AppBreadcrumbItem.text(
              label: category.name,
              onTap: id == parentId
                  ? null
                  : () {
                      cubit.setParentId(id);
                      context.go(
                        '${CategoriesRoutes.categories.path}?parent=$id',
                      );
                    },
            ),
      ],
    );
  },
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  capabilities: const CrudCapabilities(duplicate: true, bulkSelection: true),
  statsBuilder: (slot) => CategoryStatsBar(
    tree: slot.cubit.tree,
    query: slot.state.query,
    onSelected: (filter) {
      switch (filter) {
        case CategoryStatsFilter.all:
          slot.cubit.clearFilters();
          break;
        case CategoryStatsFilter.active:
          slot.cubit.clearFilters();
          slot.cubit.setStatus(CategoryStatusFilter.active);
          break;
        case CategoryStatsFilter.inactive:
          slot.cubit.clearFilters();
          slot.cubit.setStatus(CategoryStatusFilter.inactive);
          break;
        case CategoryStatsFilter.roots:
          slot.cubit.clearFilters();
          slot.cubit.setLevel(CategoryLevelFilter.roots);
          break;
        case CategoryStatsFilter.leaves:
          slot.cubit.clearFilters();
          slot.cubit.setLevel(CategoryLevelFilter.leaves);
          break;
        case CategoryStatsFilter.withoutProducts:
          slot.cubit.clearFilters();
          slot.cubit.setUsage(CategoryUsageFilter.withoutProducts);
          break;
      }
    },
  ),
  flows: CrudFlowsConfig<CategoryNode, CategoriesListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showCategoryEditor(
          context,
          category: item?.category,
          duplicate: duplicate,
          tree: context.read<CategoriesListCubit>().tree,
        )) !=
        null,
    onSaved: (cubit, {required isNew}) => cubit.onCategorySaved(isNew: isNew),
    itemLabel: (node) => node.category.name,
    delete: (cubit, node) => cubit.delete(node),
    activate: (cubit, node) => cubit.activate(node.id),
    deactivate: (cubit, node) => cubit.deactivate(node.id),
    isActive: (node) => node.category.isActive,
    canDelete: (node) => node.canDelete,
    hideDeleteWhenCannotDelete: true,
    deactivateMessage: (_, node) => node.activeChildCount == 0
        ? null
        : (
            key: CategoriesKeys.deactivateWithChildrenMessage,
            args: {'count': node.activeChildCount.toString()},
          ),
    labels: categoriesCrudLabels,
  ),
  bulk: CrudBulkConfig<CategoryNode, CategoriesListCubit>(
    activateLabelKey: CategoriesKeys.bulkActivate,
    deactivateLabelKey: CategoriesKeys.bulkDeactivate,
    deleteLabelKey: CategoriesKeys.bulkDelete,
    deactivateTitleKey: CategoriesKeys.bulkDeactivateTitle,
    deactivateMessageKey: CategoriesKeys.bulkDeactivateMessage,
    deleteTitleKey: CategoriesKeys.bulkDeleteTitle,
    deleteMessageKey: CategoriesKeys.bulkDeleteMessage,
    activate: (cubit, items) => cubit.bulkActivate(items),
    deactivate: (cubit, items) => cubit.bulkDeactivate(items),
    delete: (cubit, items) => cubit.bulkDelete(items),
  ),
  dataSection: buildCategoriesDataSection,
);
