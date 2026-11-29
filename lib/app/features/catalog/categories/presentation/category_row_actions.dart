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
}) => [
  AppRowAction(
    icon: node.category.isActive ? AppIcons.block : AppIcons.restore,
    labelKey: node.category.isActive
        ? CategoriesKeys.deactivate
        : CategoriesKeys.activate,
    onPressed: onToggleStatus,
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
      title: const AppText(
        CategoriesKeys.deactivateChoiceTitle,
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
          CategoriesKeys.deactivateParentOnly,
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
