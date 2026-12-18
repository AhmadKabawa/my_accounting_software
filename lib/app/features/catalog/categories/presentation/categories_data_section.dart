import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/extensions/access_extension.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_list_query.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_node.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/cubit/categories_list/categories_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/dialogs/category_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/category_row_actions.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/routing/categories_routes.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/categories_flat_results_note.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/categories_parent_route_sync.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/category_card.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/category_details_panel.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/category_identity.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/widgets/category_status_badge.dart';

const categoriesCrudLabels = CrudLabels(
  edit: CategoriesKeys.edit,
  duplicate: CategoriesKeys.duplicate,
  delete: CategoriesKeys.delete,
  activate: CategoriesKeys.activate,
  deactivate: CategoriesKeys.deactivate,
  deleteConfirmationTitle: CategoriesKeys.delete,
  deleteConfirmationMessage: CategoriesKeys.deleteMessage,
  deactivateConfirmationTitle: CategoriesKeys.deactivateTitle,
  deactivateConfirmationMessage: CategoriesKeys.deactivateMessage,
);

Widget buildCategoriesDataSection(
  CrudDataContext<CategoryNode, CategoryListQuery, CategoriesListCubit> data,
) => CategoriesParentRouteSync(
  child: Builder(
    builder: (context) {
      final flows = data.flows;
      final canManage = context.can(data.permission) && flows != null;

      Widget buildPanel(
        CategoryNode node, {
        required double width,
        required VoidCallback close,
        required ValueChanged<int> selectChild,
      }) {
        final tree = data.cubit.tree;
        if (tree == null) return const SizedBox.shrink();

        void addChild() {
          if (!canManage) return;
          showCategoryEditor(
            context,
            tree: tree,
            initialParentId: node.id,
          ).then((saved) {
            if (saved != null && context.mounted) {
              flows.onSaved(data.cubit, isNew: true);
            }
          });
        }

        return CategoryDetailsPanel(
          node: node,
          tree: tree,
          width: width,
          canManage: canManage,
          onClose: close,
          onSelectChild: selectChild,
          onEdit: canManage ? () => flows.edit(context, item: node) : null,
          onAddChild: canManage ? addChild : null,
          onToggleStatus: canManage
              ? () {
                  if (node.category.isActive) {
                    confirmCategoryDeactivation(
                      context: context,
                      node: node,
                      tree: tree,
                      cubit: data.cubit,
                    );
                  } else {
                    flows.toggleStatus(context, node);
                  }
                }
              : null,
          onDuplicate: canManage
              ? () => flows.edit(context, item: node, duplicate: true)
              : null,
          onDelete: canManage && node.canDelete
              ? () {
                  flows
                      .deleteItem(context, node)
                      .whenComplete(() => data.cubit.selectDetails(null));
                }
              : null,
        );
      }

      void openMobileDetails(CategoryNode initial) {
        final tree = data.cubit.tree;
        if (tree == null) return;
        var current = initial;
        final allNodes = tree.visible(expandedIds: tree.parentIds);
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (sheetContext) => StatefulBuilder(
            builder: (sheetContext, setSheetState) => SingleChildScrollView(
              child: buildPanel(
                current,
                width: MediaQuery.sizeOf(sheetContext).width,
                close: () => Navigator.of(sheetContext).pop(),
                selectChild: (id) {
                  final next = allNodes.firstWhere(
                    (candidate) => candidate.id == id,
                  );
                  setSheetState(() => current = next);
                },
              ),
            ),
          ),
        );
      }

      void enterCategory(CategoryNode node) {
        if (data.query.hasActiveFilters || !node.hasChildren) return;
        data.cubit.selectDetails(null);
        data.cubit.setParentId(node.id);
        context.go('${CategoriesRoutes.categories.path}?parent=${node.id}');
      }

      final section =
          CrudDataSection<CategoryNode, CategoryListQuery, CategoriesListCubit>(
            data: data,
            columns: [
              DataTableColumn<CategoryNode>(
                labelKey: CategoriesKeys.categoryName,
                priority: DataTableColumnPriority.primary,
                flex: 3,
                cellBuilder: (_, node) => CategoryIdentity(
                  node: node,
                  onToggle: node.hasChildren
                      ? () => data.cubit.toggleExpanded(node.id)
                      : null,
                  showPathForDeep: true,
                  onEnter: !data.query.hasActiveFilters && node.hasChildren
                      ? () => enterCategory(node)
                      : null,
                ),
              ),
              DataTableColumn<CategoryNode>(
                labelKey: CategoriesKeys.description,
                priority: DataTableColumnPriority.secondary,
                flex: 2,
                cellBuilder: (cellContext, node) => AppText.raw(
                  node.category.description?.trim() ?? '',
                  color: cellContext.ui.theme.colors.onSurfaceVariant,
                  maxLines: 2,
                ),
              ),
              DataTableColumn<CategoryNode>(
                labelKey: CategoriesKeys.products,
                numeric: true,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (_, node) => node.category.productCount == null
                    ? const AppText(CommonKeys.noValue)
                    : AppText.raw(node.category.productCount.toString()),
              ),
              DataTableColumn<CategoryNode>(
                labelKey: CategoriesKeys.status,
                cellBuilder: (_, node) => CategoryStatusBadge(node.category),
              ),
              DataTableColumn<CategoryNode>(
                labelKey: CategoriesKeys.updatedAt,
                priority: DataTableColumnPriority.secondary,
                cellBuilder: (cellContext, node) =>
                    node.category.updatedAt == null
                    ? const AppText(CommonKeys.noValue)
                    : AppText.raw(
                        MaterialLocalizations.of(
                          cellContext,
                        ).formatShortDate(node.category.updatedAt!),
                      ),
              ),
            ],
            labels: categoriesCrudLabels,
            extraRowActions: (actionContext, node) => !canManage
                ? const []
                : buildCategoryExtraRowActions(
                    context: actionContext,
                    node: node,
                    tree: data.cubit.tree,
                    onSaved: () {
                      flows.onSaved(data.cubit, isNew: true);
                    },
                    onToggleStatus: () {
                      if (node.category.isActive) {
                        confirmCategoryDeactivation(
                          context: actionContext,
                          node: node,
                          tree: data.cubit.tree,
                          cubit: data.cubit,
                        );
                      } else {
                        flows.toggleStatus(actionContext, node);
                      }
                    },
                    onReorder: () {
                      final tree = data.cubit.tree;
                      if (tree == null) return;
                      showCategorySiblingReorderDialog(
                        context: actionContext,
                        node: node,
                        tree: tree,
                        cubit: data.cubit,
                      );
                    },
                  ),
            cardBuilder: (_, node) => CategoryCard(
              node: node,
              onToggle: node.hasChildren
                  ? () => data.cubit.toggleExpanded(node.id)
                  : null,
              onEnter: !data.query.hasActiveFilters && node.hasChildren
                  ? () => enterCategory(node)
                  : null,
            ),
            onRowTap: (node) {
              if (!context.ui.screen.isMobile) {
                data.cubit.selectDetails(node.id);
              } else {
                openMobileDetails(node);
              }
            },
            icon: AppIcons.checklist,
            emptyTitleKey: CategoriesKeys.empty,
            emptyDescriptionKey: CategoriesKeys.emptyDescription,
            noResultsTitleKey: CategoriesKeys.noResults,
            noResultsDescriptionKey: CategoriesKeys.noResultsDescription,
          );

      final content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (data.query.parentId != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                CategoriesKeys.backToParent,
                variant: AppButtonVariant.text,
                icon: AppIcons.chevronStart,
                onPressed: () {
                  final parent = data.cubit.tree?.byId(data.query.parentId!);
                  final nextParent = parent?.parentId;
                  data.cubit.setParentId(nextParent);
                  context.go(
                    nextParent == null
                        ? CategoriesRoutes.categories.path
                        : '${CategoriesRoutes.categories.path}?parent=$nextParent',
                  );
                },
              ),
            ),
          if (data.query.hasActiveFilters) const CategoriesFlatResultsNote(),
          section,
        ],
      );

      if (context.ui.screen.isMobile) return content;
      return ValueListenableBuilder<int?>(
        valueListenable: data.cubit.selectedId,
        builder: (context, selectedId, _) {
          final tree = data.cubit.tree;
          final selectedNode = selectedId == null
              ? null
              : tree?.nodeById(selectedId);
          final selectedVisible = data.rows.any((row) => row.id == selectedId);
          if (selectedNode == null ||
              tree == null ||
              (data.query.hasActiveFilters && !selectedVisible)) {
            return content;
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              final panelWidth = AppComponentSize.cardWidth.of(context);
              final minimumListWidth = AppComponentSize.cardWidth.of(context);
              final panel = buildPanel(
                selectedNode,
                width: panelWidth,
                close: () => data.cubit.selectDetails(null),
                selectChild: data.cubit.selectDetails,
              );
              if (context.ui.screen.isDesktop &&
                  constraints.maxWidth - panelWidth >= minimumListWidth) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: content),
                    panel,
                  ],
                );
              }
              return Stack(
                alignment: AlignmentDirectional.topEnd,
                children: [
                  content,
                  Material(
                    color: context.ui.theme.colors.surface,
                    child: panel,
                  ),
                ],
              );
            },
          );
        },
      );
    },
  ),
);
