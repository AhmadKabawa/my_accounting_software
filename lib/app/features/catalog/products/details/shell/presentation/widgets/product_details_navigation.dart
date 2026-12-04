import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_block_frame.dart';

class ProductDetailsBlockList extends StatelessWidget {
  const ProductDetailsBlockList({
    required this.blocks,
    required this.scope,
    required this.anchorKeys,
  });

  final List<ProductBlockSpec> blocks;
  final ProductDetailsScope scope;
  final Map<String, GlobalKey> anchorKeys;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final block in blocks)
        ProductBlockFrame(
          key: anchorKeys.putIfAbsent(block.anchorId, GlobalKey.new),
          spec: block,
          readOnly: scope.readOnly,
          child: block.builder(context, scope),
        ),
    ],
  );
}

class ProductDetailsPinnedStageHeader extends SliverPersistentHeaderDelegate {
  const ProductDetailsPinnedStageHeader({
    required this.height,
    required this.child,
  });

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Material(
    color: context.ui.theme.colors.surface,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.md),
      child: child,
    ),
  );

  @override
  bool shouldRebuild(ProductDetailsPinnedStageHeader oldDelegate) =>
      height != oldDelegate.height || child != oldDelegate.child;
}

class ProductDetailsStageNavigation extends StatelessWidget {
  const ProductDetailsStageNavigation({
    required this.selected,
    required this.dirtyStages,
    required this.onSelected,
  });

  final ProductStage selected;
  final Set<ProductStage> dirtyStages;
  final ValueChanged<ProductStage> onSelected;

  @override
  Widget build(BuildContext context) {
    final stages = ProductDetailsShellKeys.stageKeys;
    if (ScreenEngine.isMobile(context)) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final stage in ProductStage.values)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: context.ui.spacing.sm,
                ),
                child: _stageButton(context, stages, stage),
              ),
          ],
        ),
      );
    }

    return SizedBox(
      height: context.ui.size.height(AppComponentSize.hitArea),
      child: Row(
        children: [
          for (final stage in ProductStage.values)
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: stage == ProductStage.review
                      ? context.ui.spacing.none
                      : context.ui.spacing.sm,
                ),
                child: _stageButton(context, stages, stage),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stageButton(
    BuildContext context,
    List<AppKey> stages,
    ProductStage stage,
  ) {
    final label = _StageLabel(
      label: stages[stage.index],
      dirty: dirtyStages.contains(stage),
    );
    final child = stage == selected
        ? FilledButton(
            onPressed: () => onSelected(stage),
            child: label,
          )
        : OutlinedButton(
            onPressed: () => onSelected(stage),
            child: label,
          );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: context.ui.size.height(AppComponentSize.hitArea),
      ),
      child: child,
    );
  }
}

class _StageLabel extends StatelessWidget {
  const _StageLabel({required this.label, required this.dirty});

  final AppKey label;
  final bool dirty;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      AppText(label, type: AppTextType.labelLarge),
      if (dirty) ...[
        AppIcon(
          AppIcons.warning,
          size: AppIconSize.sm,
          tone: AppIconTone.warning,
        ),
      ],
    ],
  );
}

class ProductDetailsStageGroups extends StatelessWidget {
  const ProductDetailsStageGroups({
    required this.selected,
    required this.blocks,
    required this.onSelected,
  });

  final ProductStageGroup? selected;
  final List<ProductBlockSpec> blocks;
  final void Function(ProductDetailsSection? section, String anchor) onSelected;

  @override
  Widget build(BuildContext context) {
    final selectionColors = AppChipSelectionColors.from(
      context.ui.theme.colors,
    );
    final groups = [
      ProductStageGroup.identity,
      ProductStageGroup.classification,
      ProductStageGroup.advanced,
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
        child: Row(
          children: [
            for (final group in groups)
              if (blocks.any((block) => block.stageGroup == group))
                Padding(
                  padding: context.ui.padding.directional(end: AppSpacing.sm),
                  child: ChoiceChip(
                    label: AppText(
                      _groupLabel(group),
                      color: selected == group
                          ? selectionColors.foreground
                          : null,
                    ),
                    selected: selected == group,
                    selectedColor: selectionColors.background,
                    checkmarkColor: selectionColors.checkmark,
                    side: BorderSide(
                      color: selected == group
                          ? selectionColors.border
                          : context.ui.theme.colors.outlineVariant,
                      width: (selected == group
                              ? AppBorderWidth.thick
                              : AppBorderWidth.thin)
                          .of(context),
                    ),
                    onSelected: (_) {
                      final first = blocks.firstWhere(
                        (block) => block.stageGroup == group,
                      );
                      onSelected(first.section, first.anchorId);
                    },
                  ),
                ),
          ],
        ),
      ),
    );
  }

  AppKey _groupLabel(ProductStageGroup group) => switch (group) {
    ProductStageGroup.identity => ProductDetailsShellKeys.identityGroup,
    ProductStageGroup.classification =>
      ProductDetailsShellKeys.classificationGroup,
    ProductStageGroup.advanced => ProductDetailsShellKeys.advancedGroup,
  };
}

class ProductDetailsPreviewPlaceholder extends StatelessWidget {
  const ProductDetailsPreviewPlaceholder();

  @override
  Widget build(BuildContext context) =>
      Center(child: AppText(ProductDetailsShellKeys.previewPending));
}
