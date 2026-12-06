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

export 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_preview_panel.dart';
export 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_stage_groups.dart';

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
    this.horizontalPadding = 0,
  });

  final double height;
  final Widget child;
  final double horizontalPadding;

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
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: overlapsContent
                ? context.ui.theme.colors.outlineVariant
                : Colors.transparent,
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: context.ui.spacing.md,
          horizontal: horizontalPadding,
        ),
        child: child,
      ),
    ),
  );

  @override
  bool shouldRebuild(ProductDetailsPinnedStageHeader oldDelegate) =>
      height != oldDelegate.height ||
      horizontalPadding != oldDelegate.horizontalPadding ||
      child != oldDelegate.child;
}

class ProductDetailsStageNavigation extends StatelessWidget {
  const ProductDetailsStageNavigation({
    required this.selected,
    required this.dirtyStages,
    required this.onSelected,
    this.contentPadding = EdgeInsets.zero,
  });

  final ProductStage selected;
  final Set<ProductStage> dirtyStages;
  final ValueChanged<ProductStage> onSelected;

  /// Start/end gutter for the scrolling (non-desktop) layout, so the first
  /// and last buttons align with the page content but can scroll past it.
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final stages = ProductDetailsShellKeys.stageKeys;
    final desktop = ScreenEngine.isDesktop(context);
    final gap = context.ui.spacing.sm;
    final buttons = Row(
      mainAxisSize: desktop ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final stage in ProductStage.values)
          () {
            final button = Padding(
              padding: EdgeInsetsDirectional.only(
                end: stage == ProductStage.review
                    ? context.ui.spacing.none
                    : gap,
              ),
              child: _stageButton(context, stages, stage),
            );
            return desktop ? Expanded(child: button) : button;
          }(),
      ],
    );
    return SizedBox(
      height: context.ui.size.height(AppComponentSize.hitArea),
      child: desktop
          ? buttons
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: contentPadding,
              child: buttons,
            ),
    );
  }

  Widget _stageButton(
    BuildContext context,
    List<AppKey> stages,
    ProductStage stage,
  ) {
    final label = _StageLabel(
      step: stage.index + 1,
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
    required this.step,
    required this.label,
    required this.dirty,
    required this.selected,
  });

  final int step;
  final AppKey label;
  final bool dirty;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.ui.theme.colors;
    final foreground = selected ? colors.onPrimary : null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: context.ui.spacing.xl,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: foreground ?? colors.outlineVariant),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText.raw(
                  '$step',
                  type: AppTextType.labelMedium,
                  color: foreground,
                ),
              ),
            ),
          ),
        ),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
        Flexible(
          child: AppText(
            label,
            type: AppTextType.labelLarge,
            color: foreground,
            maxLines: 1,
            useEllipsis: true,
          ),
        ),
        if (dirty) ...[
          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
          AppIcon(
            AppIcons.warning,
            size: AppIconSize.sm,
            tone: AppIconTone.warning,
          ),
        ],
      ],
    );
  }
}


/// Secondary navigation for the two editors that share the configuration stage.
class ProductDetailsConfigurationNavigation extends StatelessWidget {
  const ProductDetailsConfigurationNavigation({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final ProductDetailsTab selected;
  final ValueChanged<ProductDetailsTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = appChipSelectionPalette(context.ui.theme.colors);
    final options = <({ProductDetailsTab tab, AppKey label})>[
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
