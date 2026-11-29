import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_result_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_node.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_tree.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/dialogs/category_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/cubit/categories_list/categories_list_cubit.dart';

List<AppRowAction> buildCategoryExtraRowActions({
  required BuildContext context,
  required CategoryNode node,
  required CategoryTree? tree,
  required VoidCallback onSaved,
  required VoidCallback onToggleStatus,
  required VoidCallback onReorder,
}) => [
  AppRowAction(
    icon: node.category.isActive ? AppIcons.block : AppIcons.restore,
    labelKey: node.category.isActive
        ? CategoriesKeys.deactivate
        : CategoriesKeys.activate,
    onPressed: onToggleStatus,
  ),
  if (tree != null && tree.childrenOf(node.category.parentId).length > 1)
    AppRowAction(
      icon: AppIcons.sort,
      labelKey: CategoriesKeys.reorderSiblings,
      onPressed: onReorder,
    ),
  AppRowAction(
    icon: AppIcons.add,
    labelKey: CategoriesKeys.addChild,
    onPressed: tree == null
        ? null
        : () {
            showCategoryEditor(
              context,
              tree: tree,
              initialParentId: node.id,
            ).then((saved) {
              if (saved == true && context.mounted) onSaved();
            });
          },
  ),
];


Future<void> confirmCategoryDeactivation({
  required BuildContext context,
  required CategoryNode node,
  required CategoryTree? tree,
  required CategoriesListCubit cubit,
}) async {
  final activeChildren = tree?.activeDescendantsOf(node.id) ?? const [];
  final includeChildren = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: AppText(
        activeChildren.isEmpty
            ? CategoriesKeys.deactivateTitle
            : CategoriesKeys.deactivateChoiceTitle,
        type: AppTextType.titleMedium,
      ),
      content: AppText.raw(
        activeChildren.isEmpty
            ? CategoriesKeys.deactivateMessage.tr(context: dialogContext)
            : CategoriesKeys.deactivateChoiceMessage.tr(
                context: dialogContext,
                namedArgs: {'count': activeChildren.length.toString()},
              ),
      ),
      actions: [
        AppButton(
          CategoriesKeys.cancel,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        AppButton(
          activeChildren.isEmpty
              ? CategoriesKeys.deactivate
              : CategoriesKeys.deactivateParentOnly,
          variant: AppButtonVariant.outlined,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        if (activeChildren.isNotEmpty)
          AppButton(
            CategoriesKeys.deactivateChildrenToo,
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
      ],
    ),
  );
  if (includeChildren == null || !context.mounted) return;
  final result = await cubit.deactivateWithChildren(
    node,
    includeChildren: includeChildren,
  );
  if (context.mounted) {
    await BulkResultDialog.show(
      context,
      result,
      itemLabel: (item) => item.category.name,
    );
  }
}


Future<void> showCategorySiblingReorderDialog({
  required BuildContext context,
  required CategoryNode node,
  required CategoryTree tree,
  required CategoriesListCubit cubit,
}) async {
  final original = tree.childrenOf(node.category.parentId).toList();
  if (original.length < 2) return;
  final ordered = await showDialog<List<int>>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const AppText(
          CategoriesKeys.reorderTitle,
          type: AppTextType.titleMedium,
        ),
        content: ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: original.length,
          onReorder: (oldIndex, newIndex) {
            setDialogState(() {
              if (newIndex > oldIndex) newIndex--;
              final item = original.removeAt(oldIndex);
              original.insert(newIndex, item);
            });
          },
          itemBuilder: (context, index) {
            final category = original[index];
            return ListTile(
              key: ValueKey(category.id),
              leading: AppText.raw((index + 1).toString()),
              title: AppText.raw(category.name),
            );
          },
        ),
        actions: [
          AppButton(
            CategoriesKeys.cancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          AppButton(
            CategoriesKeys.saveOrder,
            onPressed: () => Navigator.of(dialogContext).pop(
              original.map((category) => category.id).toList(),
            ),
          ),
        ],
      ),
    ),
  );
  if (ordered == null || !context.mounted) return;
  final result = await cubit.reorderSiblings(
    parentId: node.category.parentId,
    orderedIds: ordered,
  );
  if (context.mounted) {
    await BulkResultDialog.show(
      context,
      result,
      itemLabel: (item) => item.category.name,
    );
  }
}
