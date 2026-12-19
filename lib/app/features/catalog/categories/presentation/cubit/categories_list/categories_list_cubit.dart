import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart'
    show Failure, ValidationFailure;
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_list_query.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_node.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_draft.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_tree.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/failures/category_failures.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/usecase/delete_category_use_case.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/usecase/get_categories_use_case.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/usecase/set_category_active_use_case.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/usecase/update_category_use_case.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/cubit/categories_list/categories_list_effect.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';

/// Lists the category tree through the shared CRUD engine.
///
/// The whole tree is loaded once and cached ([_tree]); the visible rows are a
/// flat projection of it. Opening/closing branches, searching and filtering
/// never touch the network. Every successful mutation drops the cache so the
/// next load reads fresh data (counts and parents change under a mutation).
class CategoriesListCubit
    extends
        PagedListCubit<CategoryNode, CategoryListQuery, CategoriesListEffect> {
  CategoriesListCubit({
    required GetCategoriesUseCase getCategories,
    required SetCategoryActiveUseCase setCategoryActive,
    required DeleteCategoryUseCase deleteCategory,
    required UpdateCategoryUseCase updateCategory,
    required super.flashMessages,
  }) : _getCategories = getCategories,
       _setCategoryActive = setCategoryActive,
       _deleteCategory = deleteCategory,
       _updateCategory = updateCategory,
       super(initialQuery: const CategoryListQuery());

  final GetCategoriesUseCase _getCategories;
  final SetCategoryActiveUseCase _setCategoryActive;
  final DeleteCategoryUseCase _deleteCategory;
  final UpdateCategoryUseCase _updateCategory;

  CategoryTree? _tree;
  final ValueNotifier<int?> selectedId = ValueNotifier(null);

  void selectDetails(int? id) {
    if (id == null) {
      if (selectedId.value != null) selectedId.value = null;
      return;
    }
    final tree = _tree;
    if (tree == null) return;
    var query = state.query;
    var result = _project(tree, query);
    if (!result.items.any((row) => row.id == id)) {
      query = query.cleared();
    }
    if (!query.hasActiveFilters) {
      final expanded = {...(query.expandedIds ?? tree.defaultExpandedIds)}
        ..addAll(tree.ancestorIds(id));
      query = query.withExpanded(expanded);
    }
    if (query != state.query) _reproject(query);
    if (selectedId.value != id) selectedId.value = id;
  }

  /// The loaded tree, for the editor's parent picker. Null before first load.
  CategoryTree? get tree => _tree;

  void setParentId(int? parentId) {
    final tree = _tree;
    if (parentId != null && tree != null && tree.byId(parentId) == null) {
      return;
    }
    final next = state.query.withParent(parentId);
    if (next.parentId != state.query.parentId && selectedId.value != null) {
      selectedId.value = null;
    }
    if (tree == null) {
      emit(state.copyWith(query: next));
    } else {
      _reproject(next);
    }
  }

  @override
  Future<Either<Failure, PagedResult<CategoryNode>>> fetch(
    CategoryListQuery query,
  ) async {
    var tree = _tree;
    if (tree == null) {
      final response = await _getCategories(NoParams());
      final failure = response.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
      tree = CategoryTree(response.getOrElse(() => const []));
      _tree = tree;
    }
    query = state.query;
    if (query.parentId != null && tree.byId(query.parentId!) == null) {
      query = query.withParent(null);
      emit(state.copyWith(query: query));
    }
    final result = _project(tree, query);
    final selected = selectedId.value;
    if (selected != null && !result.items.any((row) => row.id == selected)) {
      selectedId.value = null;
    }
    return Right(result);
  }

  PagedResult<CategoryNode> _project(
    CategoryTree tree,
    CategoryListQuery query,
  ) {
    if (!query.hasActiveFilters) {
      final rows = tree.visibleChildren(query.parentId);
      rows.sort(_compareVisibleRows(query));
      return PagedResult(
        items: rows,
        totalCount: rows.length,
        currentPage: 1,
        totalPages: 1,
      );
    }
    final rows = tree.filtered(
      search: query.search,
      isActive: query.status.isActive,
      level: query.level,
      usage: query.usage,
      sortCriteria: query.sortCriteria,
    );
    final pages = math.max(1, (rows.length / query.pageSize).ceil());
    final page = query.page.clamp(1, pages);
    final start = (page - 1) * query.pageSize;
    return PagedResult(
      items: rows.skip(start).take(query.pageSize).toList(),
      totalCount: rows.length,
      currentPage: page,
      totalPages: pages,
    );
  }

  int Function(CategoryNode, CategoryNode) _compareVisibleRows(
    CategoryListQuery query,
  ) => (a, b) {
    for (final criterion in query.sortCriteria.criteria) {
      final comparison = switch (criterion.field) {
        CategorySortField.name => a.category.name.toLowerCase().compareTo(
          b.category.name.toLowerCase(),
        ),
        CategorySortField.sortOrder => a.category.sortOrder.compareTo(
          b.category.sortOrder,
        ),
        CategorySortField.productCount =>
          (a.category.productCount ?? -1).compareTo(
            b.category.productCount ?? -1,
          ),
      };
      if (comparison != 0) {
        return criterion.ascending ? comparison : -comparison;
      }
    }
    return a.id.compareTo(b.id);
  };

  /// Re-projects the cached tree without a network call or a loading flash.
  void _reproject(CategoryListQuery query) {
    final tree = _tree;
    if (tree == null) return;
    selection.clear();
    final projected = _project(tree, query);
    final selected = selectedId.value;
    if (selected != null && !projected.items.any((row) => row.id == selected)) {
      selectedId.value = null;
    }
    emit(
      state.copyWith(
        query: query,
        result: projected,
        status: PagedListStatus.ready,
        clearFailure: true,
      ),
    );
  }

  Future<Either<Failure, Unit>> _invalidating(
    Future<Either<Failure, Unit>> Function() action,
  ) async {
    final response = await action();
    if (response.isRight()) _tree = null;
    return response;
  }

  @override
  Failure? beforeDelete(CategoryNode item) {
    if (item.childCount > 0 || (item.category.productCount ?? 0) > 0) {
      return const CategoryInUseFailure();
    }
    if (item.category.productCount == null) {
      return const CategoryUsageUnknownFailure();
    }
    return null;
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(CategoryNode item) =>
      _invalidating(() => _deleteCategory(item.category.id));

  @override
  AppKey get deletedMessageKey => CategoriesKeys.deleted;

  @override
  CategoriesListEffect buildMutationEffect(PagedMutationKind kind) =>
      CategoriesMutatedEffect(switch (kind) {
        PagedMutationKind.created => CategoriesMutationKind.created,
        PagedMutationKind.updated => CategoriesMutationKind.updated,
        PagedMutationKind.statusChanged => CategoriesMutationKind.statusChanged,
        PagedMutationKind.deleted => CategoriesMutationKind.deleted,
      });

  // The shared base only reloads; a local page change needs no network.
  @override
  Future<void> setPage(int page) async {
    if (page < 1 || page == state.query.page) return;
    _reproject(state.query.withPage(page));
  }

  @override
  void searchChanged(String value) {
    if (state.query.search == value) return;
    _reproject(state.query.withSearch(value));
  }

  @override
  Future<void> clearFilters() async {
    final query = state.query;
    if (!query.hasActiveFilters &&
        query.sortField == CategorySortField.sortOrder &&
        query.sortAscending) {
      return;
    }
    _reproject(query.cleared());
  }

  Future<void> setStatus(CategoryStatusFilter status) async {
    if (state.query.status == status) return;
    _reproject(state.query.withStatus(status));
  }

  void setLevel(CategoryLevelFilter level) {
    if (state.query.level == level &&
        state.query.usage == CategoryUsageFilter.all) {
      return;
    }
    _reproject(state.query.withUsage(CategoryUsageFilter.all).withLevel(level));
  }

  void setUsage(CategoryUsageFilter usage) {
    if (state.query.usage == usage &&
        state.query.level == CategoryLevelFilter.all) {
      return;
    }
    _reproject(state.query.withLevel(CategoryLevelFilter.all).withUsage(usage));
  }

  void setSort(CategorySortField field, bool ascending) {
    _reproject(state.query.withSort(field: field, ascending: ascending));
  }

  void setSortCriteria(SortCriteria<CategorySortField> criteria) {
    _reproject(state.query.withSortCriteria(criteria));
  }

  /// Opens or closes one branch.
  void toggleExpanded(int id) {
    final tree = _tree;
    if (tree == null) return;
    final open = {...(state.query.expandedIds ?? tree.defaultExpandedIds)};
    if (!open.remove(id)) open.add(id);
    _reproject(state.query.withExpanded(open));
  }

  void expandAll() {
    final tree = _tree;
    if (tree == null) return;
    _reproject(state.query.withExpanded(tree.parentIds));
  }

  void collapseAll() => _reproject(state.query.withExpanded(const {}));

  Future<Either<Failure, Unit>> activate(int id) => _setActive(id, true);

  Future<Either<Failure, Unit>> deactivate(int id) => _setActive(id, false);

  Future<BulkResult<CategoryNode>> bulkActivate(Iterable<CategoryNode> items) =>
      _bulkSetActive(items, true);

  Future<BulkResult<CategoryNode>> bulkDeactivate(
    Iterable<CategoryNode> items,
  ) {
    final originalTree = _tree;
    final deactivatedIds = <int>{};
    final ordered = items.toList()
      ..sort((a, b) {
        final byDepth = b.depth.compareTo(a.depth);
        return byDepth != 0 ? byDepth : a.id.compareTo(b.id);
      });
    return runBulk(
      items: ordered,
      kind: PagedMutationKind.statusChanged,
      successMessage: CategoriesKeys.statusUpdated,
      action: (item) async {
        final remainingActiveDescendants =
            originalTree
                ?.activeDescendantsOf(item.id)
                .where((child) => !deactivatedIds.contains(child.id)) ??
            const [];
        if (remainingActiveDescendants.isNotEmpty) {
          return const Left(CategoryInUseFailure());
        }
        final result = await _invalidating(
          () => _setCategoryActive(
            SetCategoryActiveParams(id: item.id, isActive: false),
          ),
        );
        if (result.isRight()) deactivatedIds.add(item.id);
        return result;
      },
    );
  }

  Future<BulkResult<CategoryNode>> _bulkSetActive(
    Iterable<CategoryNode> items,
    bool isActive,
  ) => runBulk(
    items: items,
    kind: PagedMutationKind.statusChanged,
    successMessage: CategoriesKeys.statusUpdated,
    action: (item) => _invalidating(
      () => _setCategoryActive(
        SetCategoryActiveParams(id: item.id, isActive: isActive),
      ),
    ),
  );

  /// Deletes selected leaves before their ancestors. A parent is eligible
  /// only after every original child was successfully deleted in this batch.
  Future<BulkResult<CategoryNode>> bulkDelete(Iterable<CategoryNode> items) {
    final originalTree = _tree;
    final deletedIds = <int>{};
    final ordered = items.toList()
      ..sort((a, b) {
        final byDepth = b.depth.compareTo(a.depth);
        return byDepth != 0 ? byDepth : a.id.compareTo(b.id);
      });

    return runBulk(
      items: ordered,
      kind: PagedMutationKind.deleted,
      successMessage: CategoriesKeys.deleted,
      action: (item) async {
        final productCount = item.category.productCount;
        if (productCount == null) {
          return const Left(CategoryUsageUnknownFailure());
        }
        if (productCount > 0) {
          return const Left(CategoryInUseFailure());
        }

        final originalChildren = originalTree?.childrenOf(item.id) ?? const [];
        if (originalChildren.any((child) => !deletedIds.contains(child.id)) ||
            (originalTree == null && item.childCount > 0)) {
          return const Left(CategoryInUseFailure());
        }

        final result = await _deleteCategory(item.category.id);
        result.fold((_) {}, (_) {
          deletedIds.add(item.id);
          _tree = null;
        });
        return result;
      },
    );
  }

  /// Persists the new sort_order for one complete sibling set.
  Future<BulkResult<CategoryNode>> reorderSiblings({
    required int? parentId,
    required List<int> orderedIds,
  }) {
    final tree = _tree;
    if (tree == null || tree.isEmpty || orderedIds.isEmpty) {
      return Future.value(
        BulkResult<CategoryNode>(successCount: 0, failures: const []),
      );
    }
    final siblings = tree.childrenOf(parentId);
    final siblingIds = siblings.map((item) => item.id).toSet();
    if (siblingIds.length != orderedIds.length ||
        !siblingIds.containsAll(orderedIds)) {
      final nodes = tree.visible(expandedIds: tree.parentIds);
      final fallback = nodes.first;
      return Future.value(
        BulkResult(
          successCount: 0,
          failures: [
            BulkFailure(
              item: fallback,
              reason: const ValidationFailure(
                messageKey: CategoriesKeys.reorderFailed,
              ),
            ),
          ],
        ),
      );
    }

    final nodes = {
      for (final node in tree.visible(expandedIds: tree.parentIds))
        node.id: node,
    };
    final orderedNodes = [
      for (final id in orderedIds)
        if (nodes[id] case final node?) node,
    ];
    final sortOrders = {
      for (var index = 0; index < orderedIds.length; index++)
        orderedIds[index]: index,
    };

    return runBulk(
      items: orderedNodes,
      kind: PagedMutationKind.updated,
      successMessage: CategoriesKeys.reordered,
      action: (node) {
        final category = node.category;
        return _invalidating(
          () => _updateCategory(
            UpdateCategoryParams(
              id: category.id,
              draft: CategoryDraft(
                parentId: category.parentId,
                name: category.name,
                slug: category.slug,
                description: category.description,
                image: category.image,
                sortOrder: sortOrders[category.id]!,
                isActive: category.isActive,
              ),
            ),
          ).then((result) => result.map((_) => unit)),
        );
      },
    );
  }

  /// Deactivates a category and, when requested, its active descendants.
  /// Children are processed deepest-first. The parent is blocked if any child
  /// failed, so the UI never leaves an inactive parent above active children.
  Future<BulkResult<CategoryNode>> deactivateWithChildren(
    CategoryNode parent, {
    required bool includeChildren,
  }) {
    final tree = _tree;
    if (includeChildren && tree == null) {
      return Future.value(
        BulkResult(
          successCount: 0,
          failures: [
            BulkFailure(
              item: parent,
              reason: const CategoryUsageUnknownFailure(),
            ),
          ],
        ),
      );
    }

    final allNodes = tree == null
        ? [parent]
        : tree.visible(expandedIds: tree.parentIds);
    final byId = {for (final node in allNodes) node.id: node};
    final children = includeChildren
        ? [
            for (final category in tree!.activeDescendantsOf(parent.id))
              if (byId[category.id] case final node?) node,
          ]
        : <CategoryNode>[];
    final ordered = [...children, parent];
    var childFailed = false;

    return runBulk(
      items: ordered,
      kind: PagedMutationKind.statusChanged,
      successMessage: CategoriesKeys.statusUpdated,
      action: (item) async {
        if (item.id == parent.id && childFailed) {
          return const Left(CategoryInUseFailure());
        }
        final result = await _invalidating(
          () => _setCategoryActive(
            SetCategoryActiveParams(id: item.id, isActive: false),
          ),
        );
        if (item.id != parent.id && result.isLeft()) childFailed = true;
        return result;
      },
    );
  }

  Future<Either<Failure, Unit>> _setActive(int id, bool isActive) =>
      runMutation(
        () => _invalidating(
          () => _setCategoryActive(
            SetCategoryActiveParams(id: id, isActive: isActive),
          ),
        ),
        kind: PagedMutationKind.statusChanged,
        successMessage: CategoriesKeys.statusUpdated,
        flashFailure: true,
        rowId: id,
      );

  @override
  Future<void> close() {
    selectedId.dispose();
    return super.close();
  }

  Future<void> onCategorySaved({required bool isNew}) {
    _tree = null;
    return reloadAfterMutation(
      isNew ? PagedMutationKind.created : PagedMutationKind.updated,
    );
  }
}
