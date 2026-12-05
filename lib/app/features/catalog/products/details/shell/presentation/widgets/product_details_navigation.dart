import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';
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
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final stage in ProductStage.values)
          Padding(
            padding: EdgeInsetsDirectional.only(
              end: stage == ProductStage.review
                  ? context.ui.spacing.none
                  : context.ui.spacing.sm,
            ),
            child: _stageButton(context, stages, stage),
          ),
      ],
    );
    return SizedBox(
      height: context.ui.size.height(AppComponentSize.hitArea),
      child: !ScreenEngine.isDesktop(context)
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: buttons,
            )
          : buttons,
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
      selected: stage == selected,
    );
    final child = stage == selected
        ? FilledButton(onPressed: () => onSelected(stage), child: label)
        : OutlinedButton(onPressed: () => onSelected(stage), child: label);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: context.ui.size.height(AppComponentSize.hitArea),
      ),
      child: child,
    );
  }
}

class _StageLabel extends StatelessWidget {
  const _StageLabel({
    required this.label,
    required this.dirty,
    required this.selected,
  });

  final AppKey label;
  final bool dirty;
  final bool selected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: AppText(
          label,
          type: AppTextType.labelLarge,
          color: selected ? context.ui.theme.colors.onPrimary : null,
          maxLines: 1,
          useEllipsis: true,
        ),
      ),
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
    final selectedPalette = appChipSelectionPalette(context.ui.theme.colors);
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
                          ? selectedPalette.foreground
                          : null,
                    ),
                    selected: selected == group,
                    selectedColor: selectedPalette.background,
                    checkmarkColor: selectedPalette.checkmark,
                    side: BorderSide(
                      color: selected == group
                          ? selectedPalette.border
                          : context.ui.theme.colors.outlineVariant,
                      width:
                          (selected == group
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


class ProductDetailsConfigurationNavigation extends StatelessWidget {
  const ProductDetailsConfigurationNavigation({
    required this.selected,
    required this.onSelected,
  });

  final ProductDetailsTab selected;
  final ValueChanged<ProductDetailsTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = appChipSelectionPalette(context.ui.theme.colors);
    final options = [
      (tab: ProductDetailsTab.colors, label: ProductColorsKeys.paletteTitle),
      (tab: ProductDetailsTab.sizes, label: ProductSizesKeys.selectionTitle),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
        child: Row(
          children: [
            for (final option in options)
              Padding(
                padding: context.ui.padding.directional(end: AppSpacing.sm),
                child: ChoiceChip(
                  label: AppText(
                    option.label,
                    color: selected == option.tab ? palette.foreground : null,
                  ),
                  selected: selected == option.tab,
                  selectedColor: palette.background,
                  checkmarkColor: palette.checkmark,
                  side: BorderSide(
                    color: selected == option.tab
                        ? palette.border
                        : context.ui.theme.colors.outlineVariant,
                    width: (selected == option.tab
                            ? AppBorderWidth.thick
                            : AppBorderWidth.thin)
                        .of(context),
                  ),
                  onSelected: (_) => onSelected(option.tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ProductDetailsPreviewPlaceholder extends StatelessWidget {
  const ProductDetailsPreviewPlaceholder();

  @override
  Widget build(BuildContext context) =>
      Center(child: AppText(ProductDetailsShellKeys.previewPending));
}
