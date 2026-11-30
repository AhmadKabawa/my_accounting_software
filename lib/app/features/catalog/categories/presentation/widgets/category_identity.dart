import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_node.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/entity/category_tree.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';

class CategoryIdentity extends StatelessWidget {
  const CategoryIdentity({
    super.key,
    required this.node,
    this.onToggle,
    this.onEnter,
    this.showPathForDeep = false,
    this.showFullPath = false,
  });

  final CategoryNode node;
  final VoidCallback? onToggle;
  final VoidCallback? onEnter;
  final bool showPathForDeep;
  final bool showFullPath;

  @override
  Widget build(BuildContext context) {
    final category = node.category;
    final showPath = node.flat || showFullPath || (showPathForDeep && node.depth > CategoryTree.maxIndentDepth);
    final parentPath = node.ancestors.length <= CategoryTree.maxVisiblePathSegments
        ? node.ancestors.join(' › ')
        : '${node.ancestors.first} › … › ${node.ancestors.last}';
    final childCountBadge = AppBadge(
      label: CategoriesKeys.childrenCount,
      labelArgs: {'count': node.childCount.toString()},
      size: AppBadgeSize.small,
      tone: AppBadgeTone.neutral,
    );
    final levelBadge = AppBadge(
      label: node.level == 1 ? CategoriesKeys.topLevel : CategoriesKeys.childLevel,
      labelArgs: node.level == 1 ? null : {'level': node.level.toString()},
      size: AppBadgeSize.small,
      tone: AppBadgeTone.neutral,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.hasBoundedWidth &&
            constraints.maxWidth <=
                context.ui.size.width(AppComponentSize.tableColumnPrimaryMin);
        final indent = showPath
            ? 0.0
            : context.ui.spacing.lg * node.depth.clamp(0, CategoryTree.maxIndentDepth).toDouble();

        return Padding(
          padding: EdgeInsetsDirectional.only(start: indent),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (node.hasChildren && onEnter != null)
                Semantics(
                  button: true,
                  label: CategoriesKeys.enterCategory.tr(context: context),
                  child: AppIconButton(
                    AppIcons.chevronEnd,
                    tooltipKey: CategoriesKeys.enterCategory,
                    onPressed: onEnter,
                    size: AppButtonSize.small,
                  ),
                )
              else
                SizedBox(width: context.ui.spacing.xl),
              if (category.image != null && category.image!.trim().isNotEmpty)
                AppImage.network(
                  category.image!,
                  width: context.ui.spacing.xl,
                  height: context.ui.spacing.xl,
                  shape: AppImageShape.rounded,
                  borderRadius: context.ui.spacing.xs,
                  errorWidget: const AppIcon(AppIcons.brokenImage),
                )
              else
                const AppIcon(AppIcons.categories, tone: AppIconTone.neutral),
              context.ui.spacing.gap(AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showPath && parentPath.isNotEmpty)
                      AppText.raw(
                        parentPath,
                        type: AppTextType.bodySmall,
                        color: context.ui.theme.colors.onSurfaceVariant,
                        maxLines: 1,
                        useEllipsis: true,
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: AppText.raw(
                            category.name,
                            type: AppTextType.titleSmall,
                            maxLines: 1,
                            useEllipsis: true,
                          ),
                        ),
                        levelBadge,
                      ],
                    ),
                    if (!showPath)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: AppText.raw(
                          category.slug,
                          type: AppTextType.bodySmall,
                          color: context.ui.theme.colors.onSurfaceVariant,
                          maxLines: 1,
                        ),
                      ),
                    if (compact && node.underInactiveAncestor)
                      AppBadge(
                        label: CategoriesKeys.underInactiveParent,
                        size: AppBadgeSize.small,
                        tone: AppBadgeTone.neutral,
                      ),
                  ],
                ),
              ),
              if (!compact && node.underInactiveAncestor)
                AppBadge(
                  label: CategoriesKeys.underInactiveParent,
                  size: AppBadgeSize.small,
                  tone: AppBadgeTone.neutral,
                ),
              if ((!compact || showFullPath) && node.childCount > 0) childCountBadge,
            ],
          ),
        );
      },
    );
  }
}
